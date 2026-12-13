# frozen_string_literal: true

class StatusPolicy < ApplicationPolicy
  def initialize(current_account, record, preloaded_relations = {})
    super(current_account, record)

    @preloaded_relations = preloaded_relations
  end

  def show?
    return false if author.unavailable?

    # A block hides the author's posts whatever the reach: the Mate link is
    # gone, but Orbit (a shared Mate), a shared Krew or an added audience
    # would otherwise still let the blocked person in.
    return false if !owned? && author_blocking?

    # A repost (a quote post) is seen only by people who could already see
    # the post it quotes (docs/decisions.md, 2026-11-08). Public originals
    # cost nothing here.
    return false if !owned? && quoted_hidden?

    # A Moment's backing Status is exactly as visible as the Moment: its
    # reach + krew while active, then the author alone once the 24h window
    # closes (Moment#visible_to?). Every single-status path (show, context,
    # favourite, reply target) goes through here, so expiry needs no sweep.
    # Reach alone doesn't know about blocks, so an author who blocked the
    # viewer keeps them out of the reactions bar as well.
    return !author_blocking? && record.moment.visible_to?(current_account) if record.kronk_moment? && record.moment.present?

    # Per-post audience, remove side (docs/spaces/feed.md (Per-post audience)):
    # a viewer explicitly removed from a gated post can never see it, even
    # if the reach tier or a krew would otherwise admit them. The author is
    # always exempt. Gated-only, so public/hot-path posts never run the
    # exclusion query.
    return false if audience_restricted? && excluded_viewer?

    # Reach tier: if the status's reach tier already admits this viewer,
    # we're done — and crucially, a public/normal post never pays for the
    # krew/grant queries below (the hot feed path).
    return true if visible_by_reach?

    # Krew is an additive audience axis (docs/spaces/krew.md,
    # docs/decisions.md): even when the reach tier
    # excludes this viewer, a member of any Krew the status targets can
    # still see it. Checked only on the reach-miss path, so it costs a
    # query only for statuses the viewer couldn't otherwise see.
    return true if viewer_in_targeted_krew?

    # Per-post audience, add side: a viewer explicitly added to the post can
    # see it even though reach + krew both missed. Also reach-miss-path only.
    viewer_granted?
  end

  def quote?
    show? && !blocking_author? && record.quote_policy_for_account(current_account, preloaded_relations: @preloaded_relations) != :denied
  end

  def reblog?
    !requires_mention? && !restricted_scope? && (!private? || owned?) && show? && !blocking_author?
  end

  def favourite?
    show? && !blocking_author?
  end

  def destroy?
    owned?
  end

  alias unreblog? destroy?

  def update?
    # A Moment's backing Status mirrors the Moment's caption; it's edited
    # through the Moment (PATCH /api/v1/moments/:id) so the two stay in step.
    owned? && !record.kronk_moment?
  end

  private

  def quoted_hidden?
    quoted = record.quote&.quoted_status
    return false if quoted.nil? || !quoted.local? || quoted.distributable?
    return false if quoted.account_id == current_account&.id

    !StatusPolicy.new(current_account, quoted).show?
  end

  # The reach-tier half of show? — the audience implied by the status's
  # `visibility` alone, ignoring any additive krew targeting.
  def visible_by_reach?
    if self_scoped?
      # Reach: self_only — the author's own timeline, no one else; or, on a
      # Mate's profile, whoever can see that profile.
      owned? || on_visible_profile?
    elsif mates_scoped?
      # Reach: mates — the author + their mutual connections.
      owned? || author_mate?
    elsif orbit_scoped?
      # Reach: orbit — mates + mates-of-mates (one hop out).
      owned? || author_mate? || in_author_orbit?
    elsif requires_mention?
      owned? || mention_exists?
    elsif private?
      owned? || following_author? || mention_exists?
    else
      current_account.nil? || (!author_blocking? && !author_blocking_domain?)
    end
  end

  def requires_mention?
    record.direct_visibility? || record.limited_visibility?
  end

  def owned?
    author.id == current_account&.id
  end

  def private?
    record.private_visibility?
  end

  def self_scoped?
    record.self_only_visibility?
  end

  def mates_scoped?
    record.mates_visibility?
  end

  def orbit_scoped?
    record.orbit_visibility?
  end

  # Local-only reach scopes that must never be reblogged into a wider
  # audience. (Krew-targeted posts are already covered: their reach tier
  # is one of these — a migrated krew post is self_only.)
  def restricted_scope?
    self_scoped? || mates_scoped? || orbit_scoped?
  end

  # "Only on <name>'s profile" (Status#profile_only?, docs/spaces/profile.md):
  # seen by whoever can see that profile. A comment under one is `self_only`
  # too (comments take their post's reach), so it follows its post.
  def on_visible_profile?
    return false if current_account.nil?

    post = profile_only_post
    profile = post&.profile_account
    profile.present? && !post.narrowed_on_own_profile? && profile.profile_visible_to?(current_account)
  end

  def profile_only_post
    return record if record.profile_only?
    return unless record.reply?

    root = record.thread_root
    root if root.profile_only?
  end

  def author_mate?
    return false if current_account.nil?

    author.mate?(current_account)
  end

  def in_author_orbit?
    return false if current_account.nil?

    author.orbit_of?(current_account)
  end

  def viewer_in_targeted_krew?
    return false if current_account.nil?

    # The join is small (a Status targets N Krews, typically 1). A
    # single EXISTS is fine at API-scale.
    KrewMembership.exists?(
      account_id: current_account.id,
      krew_id: record.krews.select(:id)
    )
  end

  # Per-post audience helpers (docs/spaces/feed.md (Per-post audience)). Only gated
  # scopes carry a people layer, so these run at most one EXISTS and never on
  # the public hot path (guarded by audience_restricted? / the reach-miss path).
  def audience_restricted?
    restricted_scope?
  end

  def excluded_viewer?
    return false if current_account.nil? || owned?

    record.excluded_accounts.exists?(current_account.id)
  end

  def viewer_granted?
    return false if current_account.nil?

    record.granted_accounts.exists?(current_account.id)
  end

  def mention_exists?
    return false if current_account.nil?

    if record.mentions.loaded?
      record.mentions.any? { |mention| mention.account_id == current_account.id }
    else
      record.mentions.exists?(account: current_account)
    end
  end

  def author_blocking_domain?
    return false if current_account.nil? || current_account.domain.nil?

    author.domain_blocking?(current_account.domain)
  end

  def blocking_author?
    return false if current_account.nil?

    @preloaded_relations[:blocking] ? @preloaded_relations[:blocking][author.id] : current_account.blocking?(author)
  end

  def author_blocking?
    return false if current_account.nil?

    @preloaded_relations[:blocked_by] ? @preloaded_relations[:blocked_by][author.id] : author.blocking?(current_account)
  end

  def following_author?
    return false if current_account.nil?

    @preloaded_relations[:following] ? @preloaded_relations[:following][author.id] : current_account.following?(author)
  end

  def author
    record.account
  end
end
