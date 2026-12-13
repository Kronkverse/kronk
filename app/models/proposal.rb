# frozen_string_literal: true

class Proposal < ApplicationRecord
  include Searchable
  include Kronk::AttachmentSource

  self.attachment_source_slug = 'kommons'

  searchable_as :kommons_proposals

  def as_json_for_search
    {
      id: id,
      title: title.to_s,
      body: body.to_s,
      summary: summary.to_s,
      created_by_account_id: created_by_account_id,
      status: status,
      categories: Array(categories),
      created_at: created_at&.to_i,
    }
  end

  CATEGORY_VALUES = %w(timeline huddle events marketplace identity moderation infrastructure app design governance).freeze

  belongs_to :created_by_account, class_name: 'Account'
  # The dev who has claimed the proposal. Set on claim, cleared on unclaim;
  # kept through actioned/closed so the record says who built it.
  belongs_to :claimed_by_account, class_name: 'Account', optional: true
  # Everyone else working on it with the claimant, in the order they joined.
  has_many :joins, -> { order(:created_at, :id) }, class_name: 'ProposalJoin', inverse_of: :proposal, dependent: :destroy
  has_many :joined_accounts, through: :joins, source: :account
  belongs_to :parent_proposal, class_name: 'Proposal', optional: true
  # The discussion thread this proposal projects into the feed as.
  #
  # Named `:discussion` rather than `:status` — the §5.5 sibling convention
  # (Answer, BoothSet, Question, Event) — because Proposal is the one model
  # that also declares `enum :status` for its own lifecycle state. A
  # `belongs_to :status` shadows that enum's reader and writer, so
  # `Proposal.new(status: :open)` raised AssociationTypeMismatch and
  # `proposal.status` returned a Status object where every caller (the
  # serializer, and the whole governance UI) expects 'open'/'vetoed'/
  # 'delivered'/'in_progress'.
  #
  # The canonical §5.5 column name `status_id` is unchanged — only the Ruby
  # association is renamed, so the storage symmetry the spec cares about holds.
  belongs_to :discussion, class_name: 'Status', optional: true, foreign_key: :status_id, inverse_of: :proposal
  has_many :child_proposals, class_name: 'Proposal', foreign_key: :parent_proposal_id, dependent: :nullify, inverse_of: :parent_proposal

  # Transitional dual-write. `discussion_status_id` is the pre-2.0.0
  # column name; `status_id` is the canonical §5.5 name. Both attributes
  # remain populated during the transition so serializers, mailers, and
  # ActivityPub keep resolving. The old column is dropped in 2.1.0.
  #
  # Both writers are guarded on `has_attribute?` so they degrade cleanly
  # the day the discussion_status_id column drops — `super` on the
  # discussion_status_id= writer would otherwise raise (no AR-generated
  # setter for a column that no longer exists). Once 2.1.0 ships and the
  # column is gone, this whole block can be deleted.
  def discussion_status_id=(value)
    super if has_attribute?(:discussion_status_id)
    self[:status_id] = value if has_attribute?(:status_id)
  end

  def status_id=(value)
    super
    self[:discussion_status_id] = value if has_attribute?(:discussion_status_id)
  end

  # Deprecated reader — new code uses `#status`. Kept for compat with
  # ActivityPub serializers, existing view partials, and external callers
  # for one release. Logs once per process on first read so the sweep to
  # `#status` can be spotted from stray call-sites during 2.0.x.
  def discussion_status
    Proposal.warn_deprecated_status_read!
    discussion
  end

  def discussion_status_id
    Proposal.warn_deprecated_status_read!
    read_attribute(:discussion_status_id) || self[:status_id]
  end

  def self.warn_deprecated_status_read!
    return if @deprecated_status_read_warned

    @deprecated_status_read_warned = true
    Rails.logger.warn('[Proposal] deprecated read of discussion_status(_id); prefer #discussion / #status_id. Column drops in 2.1.0.')
  end
  has_many :proposal_votes, dependent: :destroy
  has_many :proposal_backings, dependent: :destroy
  # The GitHub pull requests that name it (Kronk::GithubPulls).
  has_many :pull_requests, class_name: 'ProposalPullRequest', inverse_of: :proposal, dependent: :delete_all
  has_many :proposal_attachments, dependent: :destroy
  has_many :proposal_comments, dependent: :destroy
  has_many :token_transactions, dependent: :nullify
  has_many :tasks, dependent: :destroy
  has_many :budget_items, dependent: :destroy

  # The lifecycle. Integers are what's stored, so names can change without
  # rewriting a row: 3 was `delivered` and 5 `completed` until the dev-workflow
  # rename (2026-10-07). 2 (vetoed) and 4 (in_progress) are retired and were
  # remapped to open by the CollapseProposalStates migration.
  #
  #   open      — accepting backing. Nobody is on it yet.
  #   claimed   — a dev has claimed it (claimed_by_account). Still accepting
  #               backing; the dev can unclaim it back to open.
  #   actioned  — the work is built: the claimant marked it in the app, or a
  #               steward/the shell did. Backing is closed and backers are
  #               refunded. The proposer is notified and can close it.
  #   closed    — the proposer confirmed it, or it closed itself fourteen
  #               days after being actioned. The author is paid. Terminal.
  #   annulled  — a dev released it from the back end. Backers are refunded,
  #               the author is paid nothing. Terminal.
  #
  # There is deliberately no actioned -> annulled edge: once actioned, the
  # only way out is the proposer closing it. A problem found afterwards is a
  # new proposal.
  # `claimed` takes 7 rather than the free 2 or 4: those were retired states,
  # and a fresh integer means no old row or log line can be misread as one.
  enum :status, { open: 1, actioned: 3, closed: 5, annulled: 6, claimed: 7 }

  TERMINAL_STATES = %w(closed annulled).freeze
  # Still on the board and still taking backing: unclaimed or claimed.
  ACTIVE_STATES = %w(open claimed).freeze
  enum :proposal_type, { small: 0, medium: 1, large: 2 }, prefix: :type

  # Where a claimed proposal sits on the Plan. `now` is the coming release,
  # `later` carries a reason in horizon_note, and `ongoing` is a Direction:
  # an intention that is refined for months and never "done". Nil unless
  # claimed (set by claim!, cleared by unclaim!).
  enum :horizon, { now: 0, next: 1, later: 2, ongoing: 3 }, prefix: :horizon

  validates :title, presence: true, length: { maximum: 240 }
  validates :body,  presence: true
  validates :horizon_note, length: { maximum: 140 }
  validate  :categories_within_allowed_values
  validate  :node_id_registered, if: :node_id_changed?

  scope :for_node, ->(node_id) { where(node_id: node_id) }
  scope :active, -> { where(status: ACTIVE_STATES) }

  scope :recent, -> { order(created_at: :desc) }
  # Support is token backing (votes retired) — rank the board by staked total
  # so strongly-backed proposals surface without an explicit threshold.
  scope :most_backed, lambda {
    left_joins(:proposal_backings)
      .select('proposals.*, COALESCE(SUM(proposal_backings.amount), 0) AS backed_total')
      .group('proposals.id')
      .order(Arel.sql('backed_total DESC, proposals.created_at DESC'))
  }
  scope :with_category, ->(cat) { where('? = ANY(categories)', cat) }

  # True once the proposal has tasks and every one of them is done — the
  # signal that the work is complete and the proposer can finalise it. A
  # proposal with no tasks is not "done".
  def all_tasks_done?
    tasks.exists? && tasks.where.not(status: :done).none?
  end

  def participation_count
    proposal_votes.count
  end

  def support_count
    proposal_votes.where(position: :agree).count
  end

  # Challenges are a response count, not a lifecycle state. This replaces
  # veto_count and vetoed_by_votes?, which existed to feed the retired
  # vetoed status.
  def challenge_count
    proposal_votes.where(position: :block).count
  end

  def backing_total
    ProposalBacking.total_for(id)
  end

  def backed?
    backing_total.positive?
  end

  private

  def categories_within_allowed_values
    return if categories.blank?

    invalid = categories - CATEGORY_VALUES
    errors.add(:categories, "contains invalid values: #{invalid.join(', ')}") if invalid.any?
  end

  # node_id references Kronk::NodeRegistry (config, not a table). Nil is
  # allowed for classic structural proposals; a set value must resolve
  # to a registered node. Checked only when it's set or changed: a node
  # retired later (YOU into Kollection, 2026-11-23) mustn't stop the
  # proposal being actioned or closed (2026-12-08).
  def node_id_registered
    return if node_id.blank?
    return if Kronk::NodeRegistry.find(node_id)

    errors.add(:node_id, "'#{node_id}' is not a registered Kronk node")
  end
end
