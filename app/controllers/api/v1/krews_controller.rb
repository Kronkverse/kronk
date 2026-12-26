# frozen_string_literal: true

# Kronk Krews (§Krews) — a shareable audience-scoping primitive.
# Seeded (not owned); membership is opt-in. Phase 3a extends create
# to set the single seeded_by_account_id + access enum + initial
# invite token; endpoints for regenerating the token and managing
# Korner attachments / requirements land with Phase 4's UI.
#
#   GET    /api/v1/krews             (discoverable listing)
#   GET    /api/v1/krews/:id
#   POST   /api/v1/krews             (create; creator becomes seeder)
#   PATCH  /api/v1/krews/:id         (any member)
#   DELETE /api/v1/krews/:id         (archives; only a sole member)
#   POST   /api/v1/krews/:id/join    (an `approval` Krew: asks to join)
#   POST   /api/v1/krews/:id/leave
class Api::V1::KrewsController < Api::BaseController
  MANAGEMENT_ACTIONS = %i(create update destroy join leave attach detach regenerate_invite add_requirement remove_requirement).freeze
  MEMBER_ACTIONS = %i(show members chat activity update destroy join leave attach detach regenerate_invite add_requirement remove_requirement).freeze

  before_action -> { doorkeeper_authorize! :read, :'read:accounts' }, only: [:index, :show, :members, :chat, :activity]
  before_action -> { doorkeeper_authorize! :write, :'write:accounts' }, only: MANAGEMENT_ACTIONS
  before_action :require_user!, only: MANAGEMENT_ACTIONS + [:chat, :activity]
  before_action :set_krew, only: MEMBER_ACTIONS
  before_action :require_krew_in_reach!, only: [:show, :members]

  DEFAULT_LIMIT = 40
  # Faces on each row of the list: as many as the row shows, and one more.
  LIST_FACES = 5
  MEMBERS_ONLY = { error: 'members only' }.freeze

  def index
    scope = case params[:scope]
            when 'mine'
              # Krews the viewer belongs to (member or seeder). Includes
              # non-listed ones — private krews only surface here. An
              # archived Krew drops out (its page still opens by link).
              current_account.krews.active.reorder(last_activity_at: :desc)
            when 'all'
              # Listed + viewer's own, union'd. Useful for the Ж menu
              # "Krews" surface where users want both.
              listed = Krew.listed
              mine   = current_account&.krews&.active || Krew.none
              Krew.where(id: listed.select(:id)).or(Krew.where(id: mine.select(:id))).reorder(last_activity_at: :desc)
            else
              Krew.listed.order(last_activity_at: :desc)
            end

    scope = scope.limit(limit_param(DEFAULT_LIMIT))
    scope = scope.where(Krew.arel_table[:id].lt(params[:max_id])) if params[:max_id].present?
    scope = scope.where(Krew.arel_table[:id].gt(params[:min_id])) if params[:min_id].present?

    krews = scope.to_a
    render json: krews, each_serializer: REST::KrewSerializer, scope: current_user, faces: list_faces(krews)
  end

  def show
    render json: @krew, serializer: REST::KrewSerializer, scope: current_user
  end

  # GET /api/v1/krews/:id/members — the accounts in this Krew (the "who's
  # in it" faces on the detail page). Capped; the count lives on the Krew.
  # `q` narrows it by name, for picking people from the Krew (inviting to
  # an event for the Krew alone).
  def members
    accounts = @krew.members.merge(Account.without_suspended)
    accounts = accounts.where('accounts.username ILIKE :q OR accounts.display_name ILIKE :q', q: "%#{Account.sanitize_sql_like(params[:q].to_s.strip)}%") if params[:q].present?
    accounts = accounts.limit(DEFAULT_LIMIT)
    render json: accounts, each_serializer: REST::AccountSerializer
  end

  # GET /api/v1/krews/:id/chat — ensure and return the id of this Krew's
  # group-chat conversation (the Nudges KREW conversation), so the client can
  # open it in the messenger. Members only; krew_for! backfills memberships.
  def chat
    return render json: { error: 'not_a_member' }, status: 403 unless @krew.members.exists?(current_account.id)

    render json: { conversation_id: Nudges::Conversation.krew_for!(@krew).id.to_s }
  end

  # GET /api/v1/krews/:id/activity — what's happening, at the top of the Krew
  # page: the last few things done in it (Kronk::KrewActivity) and how many
  # messages in its chat the viewer hasn't read. Members only.
  def activity
    return render json: MEMBERS_ONLY, status: 403 unless @krew.member?(current_account)

    render json: {
      chat: { conversation_id: krew_chat.id.to_s, unread: krew_chat.unread_count_for(current_account) },
      lines: Kronk::KrewActivity.new(@krew, current_account).lines.map { |line| activity_line_json(line) },
    }
  end

  # A new Krew starts with no spaces: Konnecting or making something for
  # it turns its space on (decisions.md, 2026-10-25, "Konnect is the one
  # way into a Krew's spaces"), and Krew settings turns them on and off
  # (#attach). A `korner_attachments` list sent here is ignored.
  def create
    access = normalize_access_param(create_params[:access], create_params[:discoverable])
    krew_attrs = create_params.slice(:slug, :name, :description, :governance_framework, :governance_threshold).merge(
      access: access,
      seeded_by: current_account,
      last_activity_at: Time.current
    )

    # For anything not-open, plant an initial invite token so the
    # seeder can share the private surface immediately. Rotates on
    # demand via #regenerate_invite.
    krew_attrs[:invite_token] = SecureRandom.urlsafe_base64(Krew::INVITE_TOKEN_BYTES) if access != 'open'

    krew = Krew.new(krew_attrs)

    ActiveRecord::Base.transaction do
      krew.save!
      krew.krew_memberships.create!(account: current_account, role: 'seeder', source: 'direct')
      attach_requirements!(krew, params[:requirements])
    end

    send_invites!(krew, params[:invite_account_ids])

    render json: krew.reload, serializer: REST::KrewSerializer, scope: current_user
  rescue ActiveRecord::RecordInvalid => e
    render json: { error: e.message }, status: 422
  end

  # POST /api/v1/krews/:id/attach — attach a Korner to this Krew.
  # Any member. Idempotent by (krew, korner) uniqueness.
  #
  #   { korner: 'kalendar' } → creates KrewKorner row
  def attach
    return render json: MEMBERS_ONLY, status: 403 unless @krew.member?(current_account)

    slug = params.require(:korner).to_s
    return render json: { error: 'unknown_korner' }, status: 422 unless KrewKorner::KORNERS.include?(slug)

    @krew.krew_korners.find_or_create_by!(korner: slug)
    render json: @krew.reload, serializer: REST::KrewSerializer, scope: current_user
  rescue ActiveRecord::RecordInvalid => e
    render json: { error: e.message }, status: 422
  end

  # DELETE /api/v1/krews/:id/attach/:korner — detach.
  def detach
    return render json: MEMBERS_ONLY, status: 403 unless @krew.member?(current_account)

    @krew.krew_korners.where(korner: params[:korner].to_s).destroy_all
    render json: @krew.reload, serializer: REST::KrewSerializer, scope: current_user
  end

  # POST /api/v1/krews/:id/regenerate_invite — rotate the invite token.
  # Any outstanding invite link built from the previous token becomes
  # invalid the moment this returns.
  def regenerate_invite
    return render json: MEMBERS_ONLY, status: 403 unless @krew.member?(current_account)

    @krew.regenerate_invite_token!
    render json: @krew, serializer: REST::KrewSerializer, scope: current_user
  end

  # POST /api/v1/krews/:id/requirements — add a KrewRequirement.
  # ANDed with any existing rows at join time (§4).
  #
  #   { kind: 'located_in', region: 'Melbourne' }
  #   { kind: 'attending_event', event_id: 42 }
  #   { kind: 'vouched_by_member', vouch_params: { min: 1 } }
  def add_requirement
    return render json: MEMBERS_ONLY, status: 403 unless @krew.member?(current_account)

    row = @krew.krew_requirements.create!(requirement_params)
    render json: @krew.reload, serializer: REST::KrewSerializer, scope: current_user, meta: { requirement_id: row.id.to_s }
  rescue ActiveRecord::RecordInvalid => e
    render json: { error: e.message }, status: 422
  end

  # DELETE /api/v1/krews/:id/requirements/:requirement_id — remove.
  def remove_requirement
    return render json: MEMBERS_ONLY, status: 403 unless @krew.member?(current_account)

    @krew.krew_requirements.where(id: params[:requirement_id]).destroy_all
    render json: @krew.reload, serializer: REST::KrewSerializer, scope: current_user
  end

  def update
    return render json: MEMBERS_ONLY, status: 403 unless @krew.member?(current_account)

    attrs = update_params.to_h
    attrs['access'] = normalize_access_param(attrs.delete('access'), attrs.delete('discoverable')) if attrs.key?('access') || attrs.key?('discoverable')

    @krew.update!(attrs)
    # A Krew that stops being open needs its invite link, which only
    # creation used to make.
    @krew.regenerate_invite_token! if !@krew.open? && @krew.invite_token.blank?
    render json: @krew, serializer: REST::KrewSerializer, scope: current_user
  rescue ActiveRecord::RecordInvalid => e
    render json: { error: e.message }, status: 422
  end

  def destroy
    return render json: { error: 'only a Krew with one member can be archived' }, status: 403 unless @krew.sole_member?(current_account)

    @krew.update!(archived_at: Time.current)
    render json: @krew, serializer: REST::KrewSerializer, scope: current_user
  end

  def join
    return render json: @krew, serializer: REST::KrewSerializer, scope: current_user if @krew.member?(current_account)
    return render json: { error: 'krew is archived' }, status: 422 if @krew.archived?

    source = determine_join_source
    return render json: { error: 'invite_required' }, status: 403 if @krew.invite_only? && source != 'invite'
    return render json: gate_error, status: 403 if @krew.requirement_gated? && !requirements_satisfied?
    return request_to_join if @krew.approval? && source != 'invite'

    @krew.krew_memberships.create!(account: current_account, role: 'member', source: source)
    @krew.touch_activity!
    render json: @krew, serializer: REST::KrewSerializer, scope: current_user
  rescue ActiveRecord::RecordNotUnique
    # A double tap: the first one joined.
    render json: @krew.reload, serializer: REST::KrewSerializer, scope: current_user
  end

  def leave
    membership = @krew.krew_memberships.find_by(account: current_account)
    return render json: @krew, serializer: REST::KrewSerializer, scope: current_user if membership.nil?

    # Free to leave; the last one out archives the Krew.
    @krew.leave!(current_account)
    render json: @krew, serializer: REST::KrewSerializer, scope: current_user
  end

  private

  # The Krew's chat, for the page. `krew_for!` makes sure every member has a
  # place in it, one query per member, so it runs only when the chat is
  # missing or the viewer has no place in it yet, not on every page view.
  def krew_chat
    @krew_chat ||= begin
      conversation = Nudges::Conversation.find_by(kind: Nudges::Conversation::KREW, krew: @krew)
      if conversation&.memberships&.exists?(account_id: current_account.id)
        conversation
      else
        Nudges::Conversation.krew_for!(@krew)
      end
    end
  end

  def activity_line_json(line)
    {
      kind: line.kind,
      at: line.at.iso8601,
      account: ActiveModelSerializers::SerializableResource.new(line.account, serializer: REST::AccountSerializer).as_json,
      count: line.photo_count,
      album: line.album && { id: line.album.id.to_s, slug: line.album.slug, title: line.album.title },
      event: line.event && { id: line.event.id.to_s, slug: line.event.slug, title: line.event.title },
      status_id: line.status&.id&.to_s,
    }.compact
  end

  # Accept either the numeric ID or the Krew's slug. Krew#SLUG_PATTERN
  # requires a leading letter, so a slug can never be confused with a
  # numeric id — the disjunction is disjoint at the format level.
  # The first few people in each Krew of the list, oldest members first, as
  # the list's row of faces (Tal, 2026-11-11: "that could probably just be
  # profile icons"). One query for the page, not one per Krew.
  def list_faces(krews)
    return {} if krews.empty?

    ranked = KrewMembership.where(krew_id: krews.map(&:id))
                           .select('krew_memberships.*, ROW_NUMBER() OVER (PARTITION BY krew_id ORDER BY created_at, id) AS place')
    KrewMembership.from(ranked, :krew_memberships)
                  .where(place: ..(LIST_FACES + 1))
                  .includes(:account)
                  .reject { |membership| membership.account.nil? || membership.account.suspended? }
                  .group_by(&:krew_id)
  end

  def set_krew
    @krew = Krew.find_by(slug: params[:id]) || Krew.find(params[:id])
  end

  # An invite-only Krew isn't listed, so its page and its people are for
  # its members, whoever holds its invite link (`k`), and whoever has been
  # invited and not yet answered. Anyone else is told it isn't there, so
  # its name and people don't reach someone who only has its address.
  def require_krew_in_reach!
    return unless @krew.invite_only?
    return if params[:k].present? && ActiveSupport::SecurityUtils.secure_compare(params[:k].to_s, @krew.invite_token.to_s)
    return if current_account && (@krew.member?(current_account) || invited?(current_account))

    raise ActiveRecord::RecordNotFound
  end

  def invited?(account)
    Nudges::ConversationMembership.pending.joins(:conversation)
                                  .exists?(account_id: account.id, conversation: { kind: Nudges::Conversation::KREW, krew_id: @krew.id })
  end

  def create_params
    params.permit(:slug, :name, :description, :access, :discoverable, :governance_framework, :governance_threshold)
  end

  def update_params
    params.permit(:name, :description, :access, :discoverable, :governance_framework, :governance_threshold, :image, section_order: [])
  end

  # Invite people on create — the chat-request flow. Each selected account
  # is added to the Krew's group chat as a PENDING member (a request in their
  # Nudges), attributed to the inviter. They accept to join; nobody is
  # force-added. Same rules as inviting into an existing Krew
  # (Krew#invitable_accounts); runs outside the save transaction.
  def send_invites!(krew, account_ids)
    krew.invitable_accounts(account_ids, inviter: current_account).each do |account|
      Nudges::Conversation.invite_to_krew!(krew, account, current_account)
    end
  end

  # Inline requirements on create. Each entry is a hash with `kind`
  # and kind-specific data. Skips entries with an unknown kind; the
  # model's kind_carries_expected_data validation catches malformed
  # rows.
  def attach_requirements!(krew, rows)
    Array(rows).each do |row|
      row = row.to_unsafe_h if row.respond_to?(:to_unsafe_h)
      next if row.blank?
      next unless KrewRequirement::KINDS.include?(row['kind'] || row[:kind])

      krew.krew_requirements.create!(
        kind: row['kind'] || row[:kind],
        event_id: row['event_id'] || row[:event_id],
        region: row['region'] || row[:region],
        vouch_params: row['vouch_params'] || row[:vouch_params]
      )
    end
  end

  def requirement_params
    params.permit(:kind, :event_id, :region, vouch_params: {})
  end

  # Bridge param shape: prefer explicit `access`; otherwise translate
  # the legacy `discoverable` boolean (`true → open`, `false →
  # invite_only`). Rejects unknown values so callers can't smuggle
  # extra states through param aliasing.
  def normalize_access_param(access, discoverable)
    return access if Krew::ACCESS_LEVELS.include?(access.to_s)

    ActiveModel::Type::Boolean.new.cast(discoverable) == false ? 'invite_only' : 'open'
  end

  # An `approval` Krew: joining is asking. Leaves a request for the members
  # (any of them can accept it) and tells each of them. Asking twice is the
  # same request, and nobody is told twice.
  def request_to_join
    return render json: { error: 'krew is archived' }, status: 422 if @krew.archived?

    request = @krew.krew_join_requests.find_or_initialize_by(account: current_account)
    if request.new_record?
      request.save!
      Kronk::KrewJoinRequests.notify_requested(@krew, current_account)
    end

    render json: @krew, serializer: REST::KrewSerializer, scope: current_user
  end

  def determine_join_source
    params[:k].present? && params[:k] == @krew.invite_token ? 'invite' : 'direct'
  end

  def requirements_satisfied?
    @krew.krew_requirements.all? { |req| requirement_met?(req) }
  end

  def requirement_met?(req)
    case req.kind
    when 'attending_event'
      req.event_id.present? && EventRsvp.status_going.exists?(event_id: req.event_id, account_id: current_account.id)
    when 'located_in'
      # Region match is user-declared; no coordinate storage per §8
      # ("no precise coordinates"). Wired to the coarse region hint
      # the account has opted into; treat missing as unmet.
      current_account.respond_to?(:declared_region) && current_account.declared_region == req.region
    else
      # vouched_by_member is provisional (Anthemos DID vouch, not yet
      # wired) — treat as unmet until the vouch layer lands. Same
      # answer for anything that slipped past the KINDS validation.
      false
    end
  end

  def gate_error
    {
      error: 'requirements_unmet',
      unmet: @krew.krew_requirements.reject { |r| requirement_met?(r) }.map(&:kind),
    }
  end
end
