# frozen_string_literal: true

class AccountStatusesFilter
  KEYS = %i(
    pinned
    tagged
    only_media
    exclude_replies
    exclude_reblogs
  ).freeze

  attr_reader :params, :account, :current_account

  def initialize(account, current_account, params = {})
    @account         = account
    @current_account = current_account
    @params          = params
  end

  def results
    return media_tab_results if only_media?

    scope = with_profile_posts(initial_scope)

    scope.merge!(pinned_scope)     if pinned?
    scope.merge!(no_replies_scope) if exclude_replies?
    scope.merge!(no_reblogs_scope) if exclude_reblogs?
    scope.merge!(hashtag_scope)    if tagged?

    # A hidden post (a Moment's, an album photo's, a legacy Kuestion
    # answer's) is not a post on the author's profile, for anyone, the author
    # included: the Moment lives in the Home strip and the Moments korner (the
    # author's Log keeps the expired ones), the photo in its album.
    scope.without_kronk_backing_posts
  end

  private

  # The person's own posts, and what their Mates posted on their profile
  # (docs/spaces/profile.md, Posts from Mates). A post on a profile is still
  # its author's, so who may see it follows the author: everyone for a public
  # one, the author's Mates for a narrower one, and always the two people it
  # is between. One "Only on <name>'s profile" (`self_only`) is for this
  # profile, so it is seen by whoever can see the profile.
  def with_profile_posts(own)
    return own if account.unavailable? || (!anonymous? && blocked?)

    on_profile = Status.where(profile_account_id: account.id).where.not(account_id: account.id)
    return own unless on_profile.exists?

    visible =
      if anonymous?
        on_profile.distributable_visibility
      elsif author?
        on_profile
      else
        shared = on_profile.distributable_visibility
                           .or(on_profile.where(account_id: current_account.id))
                           .or(on_profile.where(visibility: %i(mates orbit private), account_id: current_account.mates.select(:id)))
        account.profile_visible_to?(current_account) ? shared.or(on_profile.where(visibility: :self_only)) : shared
      end

    Status.where(id: own.reselect(:id)).or(Status.where(id: visible.select(:id)))
  end

  def initial_scope
    return Status.none if account.unavailable?

    if anonymous?
      account.statuses.distributable_visibility
    elsif author?
      account.statuses.all # NOTE: #merge! does not work without the #all
    elsif blocked?
      Status.none
    else
      filtered_scope
    end
  end

  def filtered_scope
    scope = account.statuses.left_outer_joins(:mentions)

    visible = scope.where(visibility: permitted_visibilities).or(scope.where(mentions: { account_id: current_account.id }))
    visible = visible.or(quiet_scope(scope)) if account.profile_visible_to?(current_account)
    scope.merge!(visible.group(Status.arel_table[:id]))
    scope.merge!(filtered_reblogs_scope) if reblogs_may_occur?

    scope
  end

  # "Me" posts on the person's own profile (Status#profile_only?): quiet,
  # in no feed, but on the profile for whoever can see it, less anyone the
  # author kept out. Older Me posts have no profile and stay theirs alone;
  # one for Krews or added people is theirs (narrowed_on_own_profile?).
  def quiet_scope(scope)
    kept_out = Status.joins(:excluded_accounts).where(accounts: { id: current_account.id }).select(:id)
    scope.where(visibility: :self_only, profile_account_id: account.id)
         .where.not(id: kept_out)
         .where.not(id: Status.joins(:krews).select(:id))
         .where.not(id: Status.joins(:granted_accounts).select(:id))
  end

  def filtered_reblogs_scope
    scope = Status.left_outer_joins(reblog: :account)
    scope
      .where(reblog_of_id: nil)
      .or(
        scope
          # This is basically `Status.not_domain_blocked_by_account(current_account)`
          # and `Status.not_excluded_by_account(current_account)` but on the
          # `reblog` association. Unfortunately, there seem to be no clean way
          # to re-use those scopes in our case.
          .where(reblog: { accounts: { domain: nil } }).or(scope.where.not(reblog: { accounts: { domain: current_account.excluded_from_timeline_domains } }))
          .where.not(reblog: { account_id: current_account.excluded_from_timeline_account_ids })
      )
  end

  def media_tab_results
    return Status.none if account.unavailable?
    return Status.none if !anonymous? && blocked?

    # Own posts that have media (visibility-filtered for non-authors)
    own = account.statuses
    if anonymous?
      own = own.distributable_visibility
    elsif !author?
      visible = own.where(visibility: permitted_visibilities)
      visible = visible.or(quiet_scope(own)) if account.profile_visible_to?(current_account)
      own = visible
    end
    own = own.joins(:media_attachments).where(media_attachments: { account_id: account.id })
    own = own.where.not(post_type: :moment)

    # Public/unlisted posts from other accounts where this account is tagged in media
    tagged_in = Status.joins(media_attachments: :media_tags)
                      .where(media_tags: { account_id: account.id })
                      .where(visibility: %i(public unlisted))
                      .where.not(account_id: account.id)

    all_ids = own.pluck(:id) | tagged_in.pluck(:id)
    Status.where(id: all_ids)
  end

  def no_replies_scope
    Status.without_replies
  end

  def no_reblogs_scope
    Status.without_reblogs
  end

  def pinned_scope
    account.pinned_statuses.group(Status.arel_table[:id], StatusPin.arel_table[:created_at])
  end

  def hashtag_scope
    tag = Tag.find_normalized(params[:tagged])

    if tag
      Status.tagged_with(tag.id)
    else
      Status.none
    end
  end

  def anonymous?
    current_account.nil?
  end

  def author?
    current_account.id == account.id
  end

  def blocked?
    account.blocking?(current_account) || (current_account.domain.present? && account.domain_blocking?(current_account.domain))
  end

  def follower?
    current_account.following?(account)
  end

  # Kronk reach ladder (docs/spaces/feed.md (The reach ladder)) — is the viewer a
  # Mate of the profile owner, or in their Orbit (mate of a mate)?
  def mate?
    account.mate?(current_account)
  end

  def in_orbit?
    account.orbit_of?(current_account)
  end

  # Visibilities a non-author viewer is allowed to see on this profile.
  # Reach scopes (mates/orbit) surface here so a Mate/Orbit viewer sees
  # them on the profile, not only via home fan-out. self_only never lists
  # here — only the author (handled in #initial_scope) sees it.
  def permitted_visibilities
    visibilities = %i(public unlisted)
    visibilities << :private if follower?
    if mate?
      visibilities.push(:mates, :orbit)
    elsif in_orbit?
      visibilities << :orbit
    end
    visibilities
  end

  def reblogs_may_occur?
    !exclude_reblogs? && !only_media? && !tagged?
  end

  def pinned?
    truthy_param?(:pinned)
  end

  def only_media?
    truthy_param?(:only_media)
  end

  def exclude_replies?
    truthy_param?(:exclude_replies)
  end

  def exclude_reblogs?
    truthy_param?(:exclude_reblogs)
  end

  def tagged?
    params[:tagged].present?
  end

  def truthy_param?(key)
    ActiveModel::Type::Boolean.new.cast(params[key])
  end
end
