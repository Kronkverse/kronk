# frozen_string_literal: true

class Api::V1::ProposalsController < Api::BaseController
  # Share to feed: the reaches a post can take, and the note's length.
  SHARE_REACH = %w(public orbit mates self_only).freeze
  SHARE_NOTE_MAX = 500

  before_action -> { doorkeeper_authorize! :read, :'read:statuses' }, only: [:index, :show]
  before_action -> { doorkeeper_authorize! :write, :'write:statuses' }, only: [:create, :update, :vote, :unvote, :back, :claim, :unclaim, :place, :join, :leave, :mark_actioned, :close, :withdraw, :share]
  before_action :require_user!
  before_action :set_proposal, only: [:show, :share, :vote, :unvote, :back, :claim, :unclaim, :place, :join, :leave, :mark_actioned, :close, :withdraw, :update]
  before_action :require_creator_or_steward!, only: [:update]

  def index
    scope = Proposal.all

    scope = case params[:filter]
            when 'claimed'               then scope.claimed
            # `delivered` / `completed` are the pre-rename names, still
            # accepted for links and cached clients from before 2026-10-07.
            when 'actioned', 'delivered' then scope.actioned
            when 'closed', 'completed'   then scope.closed
            when 'annulled'              then scope.annulled
            when 'involved'              then involved_scope(scope)
            when 'drafts'                then Proposal.none # backend draft state not modelled yet; UI shows a placeholder
            else                              scope.active # open + claimed: a claim marks the card, it doesn't take it off the board
            end

    scope = scope.with_category(params[:category]) if params[:category].present? && Proposal::CATEGORY_VALUES.include?(params[:category])

    # Node-scoped listing: the Kommons tree's page-node panel asks for the
    # proposals anchored to one node (`node_id`), i.e. the feedback suggesting
    # changes to that page. When present, the viewer's cross-node actioned
    # proposals are not appended — this is a single page's list, not the board.
    #
    # Korner-scoped listing: the Space page asks for every proposal about a
    # korner — the union across all its page-nodes, whose ids are `<slug>.*`
    # (plus the bare slug). Same "not the board" treatment.
    node_scoped = params[:node_id].present? || params[:korner].present?
    scope = scope.where(node_id: params[:node_id]) if params[:node_id].present?
    if params[:korner].present?
      slug = params[:korner].to_s
      scope = scope.where('node_id = :s OR node_id LIKE :p', s: slug, p: "#{Proposal.sanitize_sql_like(slug)}.%")
    end

    # Per-user proposal-size filter (config/korners/kommons.yaml
    # `preferred_proposal_types`). Applied only to the board-style
    # listings (open / involved / closed / annulled + drafts) — a
    # node/korner-scoped list is a single page's list, not the board,
    # so the user's board preference doesn't apply there. Absence of
    # a setting row means all sizes; ditto if the user has all three
    # ticked. This is applied *before* the LIMIT so preferences shape
    # the 40-row page, not just its slice.
    scope = filter_by_preferred_sizes(scope) unless node_scoped

    scope = case params[:sort]
            when 'newest' then scope.recent
            else               scope.most_backed
            end

    active = scope.limit(40).to_a
    # A proposer's actioned proposals await their Close sign-off but fall out
    # of the default board — surface the viewer's own actioned ones on the
    # board so a handed-back proposal never becomes unreachable. (Skipped on
    # the other faces, and on node/korner single-page lists.)
    own_actioned =
      if node_scoped || %w(claimed actioned delivered closed completed annulled involved drafts).include?(params[:filter].to_s)
        []
      else
        Proposal.actioned.where(created_by_account_id: current_account.id).order(updated_at: :desc).to_a
      end
    @proposals = (own_actioned + active).uniq
    preload_people!(@proposals)
    render json: @proposals, each_serializer: REST::ProposalSerializer,
           board_stats: Kronk::ProposalBoardStats.new(@proposals, current_account)
  end

  def show
    render json: @proposal, serializer: REST::ProposalSerializer
  end

  def create
    @proposal = Proposal.new(
      proposal_params.merge(
        created_by_account: current_account,
        status: :open,
        opens_at: Time.now.utc
      )
    )
    if @proposal.save
      create_feed_status_for_proposal!(@proposal)
      render json: @proposal, serializer: REST::ProposalSerializer, status: 201
    else
      render json: { error: @proposal.errors.full_messages.to_sentence }, status: :unprocessable_entity
    end
  end

  def update
    if @proposal.update(proposal_params)
      render json: @proposal, serializer: REST::ProposalSerializer
    else
      render json: { error: @proposal.errors.full_messages.to_sentence }, status: :unprocessable_entity
    end
  end

  def vote
    return render json: { error: 'Voting is closed on this proposal.' }, status: :unprocessable_entity unless voting_open? # rubocop:disable I18n/RailsI18n/DecorateString

    vote = ProposalVote.find_or_initialize_by(proposal: @proposal, account: current_account)
    vote.assign_attributes(vote_params)

    ActiveRecord::Base.transaction do
      vote.save!

      if vote.block?
        condition_texts = Array(params.dig(:vote, :conditions)).map { |t| t.to_s.strip }.compact_blank
        vote.challenge_conditions.destroy_all
        condition_texts.each { |text| vote.challenge_conditions.create!(text: text) }
      end
    end

    # Notify the proposer that their proposal was challenged — only on the
    # transition into a block (not on re-saving an existing block, and not when
    # the challenger is the proposer). Fire-and-forget after the commit.
    if vote.block? && vote.saved_change_to_position?
      Kronk::KornerNotifier.notify(
        recipient_id: @proposal.created_by_account_id,
        from_account: current_account,
        activity: @proposal,
        type: 'proposal_challenged'
      )
    end

    render json: @proposal.reload, serializer: REST::ProposalSerializer
  rescue ActiveRecord::RecordInvalid => e
    render json: { error: e.record.errors.full_messages.to_sentence }, status: :unprocessable_entity
  end

  def unvote
    return render json: { error: 'Voting is closed on this proposal.' }, status: :unprocessable_entity unless voting_open? # rubocop:disable I18n/RailsI18n/DecorateString

    vote = @proposal.proposal_votes.find_by(account: current_account)
    vote&.destroy
    render json: @proposal.reload, serializer: REST::ProposalSerializer
  end

  # Any signed-in account stakes tokens on an open proposal. Backing closes
  # once the proposal is actioned (ProposalStates.backable?); stakes are
  # locked until it closes or is annulled, then returned.
  def back
    return render json: { error: 'Backing is closed for this proposal.' }, status: :unprocessable_entity unless Kronk::ProposalStates.backable?(@proposal) # rubocop:disable I18n/RailsI18n/DecorateString

    Kronk::Tokens.back!(current_account, @proposal, params[:amount])
    render json: @proposal.reload, serializer: REST::ProposalSerializer
  rescue Kronk::Tokens::InvalidAmount, Kronk::Tokens::InsufficientBalance, Kronk::Tokens::NotBackable => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  # A dev saying "I'm on this". Any signed-in account; nudges the proposer.
  # The dev workflow (docs/spaces/kommons.md) asks devs to clear up anything
  # unclear on the proposal thread before claiming, so a claim is a
  # commitment, not a bookmark.
  def claim
    Kronk::ProposalStates.claim!(@proposal, by: current_account)
    render json: @proposal.reload, serializer: REST::ProposalSerializer
  rescue Kronk::ProposalStates::InvalidTransition => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  # The claimant handing it back. Returns the proposal to open.
  def unclaim
    Kronk::ProposalStates.unclaim!(@proposal, by: current_account)
    render json: @proposal.reload, serializer: REST::ProposalSerializer
  rescue Kronk::ProposalStates::NotTheClaimant
    render json: { error: 'Only the dev who claimed this proposal can unclaim it.' }, status: 403 # rubocop:disable I18n/RailsI18n/DecorateString
  rescue Kronk::ProposalStates::InvalidTransition => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  # Where it sits on the Plan: now, next, later (with a reason) or ongoing.
  # The claimant or anyone who joined.
  def place
    return render json: { error: 'Unknown horizon.' }, status: :unprocessable_entity unless Proposal.horizons.key?(params[:horizon].to_s) # rubocop:disable I18n/RailsI18n/DecorateString

    Kronk::ProposalStates.place!(@proposal, by: current_account, horizon: params[:horizon], note: params[:note])
    render json: @proposal.reload, serializer: REST::ProposalSerializer
  rescue Kronk::ProposalStates::NotTheClaimant
    render json: { error: 'Only the people building this proposal can place it.' }, status: 403 # rubocop:disable I18n/RailsI18n/DecorateString
  rescue Kronk::ProposalStates::InvalidTransition, ActiveRecord::RecordInvalid => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  # Someone else getting involved in a claimed proposal. Any signed-in account;
  # nudges the claimant.
  def join
    Kronk::ProposalStates.join!(@proposal, by: current_account)
    render json: @proposal.reload, serializer: REST::ProposalSerializer
  rescue Kronk::ProposalStates::InvalidTransition => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  # Stepping back from a proposal you joined.
  def leave
    Kronk::ProposalStates.leave!(@proposal, by: current_account)
    render json: @proposal.reload, serializer: REST::ProposalSerializer
  end

  # The claimant saying the work is done — their PR has merged to main. Hands
  # the proposal back to the proposer to close. Never the proposer themselves
  # (ProposalStates.action!): a proposer building their own proposal gets it
  # actioned by a steward or `tootctl kommons action`.
  def mark_actioned
    Kronk::ProposalStates.action!(@proposal, by: current_account)
    render json: @proposal.reload, serializer: REST::ProposalSerializer
  rescue Kronk::ProposalStates::NotTheClaimant
    render json: { error: 'Only the dev who claimed this proposal can mark it actioned.' }, status: 403 # rubocop:disable I18n/RailsI18n/DecorateString
  rescue Kronk::ProposalStates::ProposerCannotAction
    render json: { error: 'You can’t mark your own proposal actioned. Ask a steward to do it.' }, status: 403 # rubocop:disable I18n/RailsI18n/DecorateString
  rescue Kronk::ProposalStates::InvalidTransition => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  # The proposer confirming an actioned proposal. This is what returns the
  # backers' stakes and pays the author. Also routed as `/complete`, the
  # pre-rename name, for clients cached from before 2026-10-07.
  def close
    Kronk::ProposalStates.close!(@proposal, by: current_account, outcome_notes: params[:outcome_notes].to_s.strip)
    render json: @proposal.reload, serializer: REST::ProposalSerializer
  rescue Kronk::ProposalStates::NotTheProposer
    render json: { error: 'Only the proposer can close this proposal.' }, status: 403 # rubocop:disable I18n/RailsI18n/DecorateString
  rescue Kronk::ProposalStates::InvalidTransition => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  # The proposer taking back a proposal they no longer want (docs/spaces/
  # kommons.md, Withdraw). Ends annulled; backers are refunded.
  def withdraw
    Kronk::ProposalStates.withdraw!(@proposal, by: current_account)
    render json: @proposal.reload, serializer: REST::ProposalSerializer
  rescue Kronk::ProposalStates::NotTheProposer
    render json: { error: 'Only the proposer can withdraw this proposal.' }, status: 403 # rubocop:disable I18n/RailsI18n/DecorateString
  rescue Kronk::ProposalStates::InvalidTransition => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  # Share to feed: a new post of your own, your note and the proposal's link,
  # which the feed draws as the proposal's card under the note (Kommons
  # "Add share function to proposals"). The proposal's own post stays its
  # discussion, so sharing never moves it. Every member can see every
  # proposal (Kronk::KornerRecords), so the reach is yours to pick.
  def share
    return forbidden if @proposal.annulled?

    status = PostStatusService.new.call(
      current_account,
      text: share_text,
      visibility: share_reach,
      application: doorkeeper_token.application
    )

    render json: status, serializer: REST::StatusSerializer
  end

  private

  def share_text
    note = params[:comment].to_s.strip.truncate(SHARE_NOTE_MAX, omission: '')
    link = "#{Rails.configuration.x.use_https ? 'https' : 'http'}://#{Rails.configuration.x.web_domain}/hub/kommons/p/#{@proposal.id}"
    [note.presence || @proposal.title, link].join("\n\n")
  end

  def share_reach
    [params[:visibility], current_account.user&.setting_default_privacy].find { |value| SHARE_REACH.include?(value.to_s) } || 'public'
  end

  # The proposer, claimant and joiners on every tile, loaded together.
  def preload_people!(proposals)
    people = [:account_stat, :user]
    ActiveRecord::Associations::Preloader.new(
      records: proposals,
      associations: [{ created_by_account: people }, { claimed_by_account: people }, { joined_accounts: people }]
    ).call
  end

  # Voting is for a proposal still on the board: open or claimed. Actioned,
  # closed and annulled ones are decided.
  def voting_open?
    Proposal::ACTIVE_STATES.include?(@proposal.status)
  end

  # Apply the viewer's `preferred_proposal_types` setting (from
  # kommons.yaml settings.preferred_proposal_types, stored in
  # UserKornerSetting.values). Returns the scope unchanged when the
  # user has no setting row or has all three sizes selected — no
  # point running an IN() that keeps every row anyway.
  def filter_by_preferred_sizes(scope)
    return scope unless current_user

    row = UserKornerSetting.find_by(user_id: current_user.id, korner_slug: 'kommons')
    prefs = row&.values&.dig('preferred_proposal_types')
    return scope unless prefs.is_a?(Array)

    allowed = prefs & Proposal.proposal_types.keys
    return scope if allowed.empty? || allowed.sort == Proposal.proposal_types.keys.sort

    scope.where(proposal_type: allowed)
  end

  # "Involved" scope for the Kommons view rotator: proposals the
  # viewer has voted on, backed, authored a comment on, claimed or joined. Union via
  # WHERE IN (three distinct subqueries) rather than joins so the
  # `.recent` / `.most_backed` order clauses further down still
  # compose without DISTINCT ON gymnastics. Signed-out callers get
  # nothing — you can't have "involved" without an identity.
  def involved_scope(scope)
    return Proposal.none if current_account.nil?

    account_id = current_account.id
    voted_ids  = ProposalVote.where(account_id: account_id).select(:proposal_id)
    backed_ids = ProposalBacking.where(account_id: account_id).select(:proposal_id)
    commented_ids = ProposalComment.where(account_id: account_id).select(:proposal_id)

    scope.where(id: voted_ids)
         .or(scope.where(id: backed_ids))
         .or(scope.where(id: commented_ids))
         .or(scope.where(claimed_by_account_id: account_id))
         .or(scope.where(id: ProposalJoin.where(account_id: account_id).select(:proposal_id)))
  end

  def set_proposal
    @proposal = Proposal.find(params[:id])
  end

  def proposal_params
    params.expect(proposal: [:title, :body, :summary, :proposal_type, :node_id, categories: []])
  end

  def vote_params
    params.expect(vote: [:position, :title, :statement])
  end

  def create_feed_status_for_proposal!(proposal)
    visibility = current_account.user&.setting_default_privacy || 'public'
    feed_status = PostStatusService.new.call(
      current_account,
      text: proposal.title,
      visibility: visibility,
      post_type: :proposal
    )
    proposal.update_columns(status_id: feed_status.id, discussion_status_id: feed_status.id)
    feed_status.update_column(:source_korner, 'kommons') # feed projection discriminator (§3.2)
  rescue => e
    Rails.logger.error("Failed to create feed status for proposal #{proposal.id}: #{e.message}")
  end

  def require_creator_or_steward!
    is_creator = @proposal.created_by_account_id == current_account.id
    is_steward = current_user.role&.can?(:administrator) || current_user.role&.can?(:manage_reports)
    forbidden unless is_creator || is_steward
  end
end
