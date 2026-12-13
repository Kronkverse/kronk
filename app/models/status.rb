# frozen_string_literal: true

# == Schema Information
#
# Table name: statuses
#
#  id                           :bigint(8)        not null, primary key
#  uri                          :string
#  text                         :text             default(""), not null
#  created_at                   :datetime         not null
#  updated_at                   :datetime         not null
#  in_reply_to_id               :bigint(8)
#  reblog_of_id                 :bigint(8)
#  url                          :string
#  sensitive                    :boolean          default(FALSE), not null
#  visibility                   :integer          default("public"), not null
#  spoiler_text                 :text             default(""), not null
#  reply                        :boolean          default(FALSE), not null
#  language                     :string
#  conversation_id              :bigint(8)
#  local                        :boolean
#  account_id                   :bigint(8)        not null
#  application_id               :bigint(8)
#  in_reply_to_account_id       :bigint(8)
#  poll_id                      :bigint(8)
#  deleted_at                   :datetime
#  edited_at                    :datetime
#  trendable                    :boolean
#  ordered_media_attachment_ids :bigint(8)        is an Array
#  fetched_replies_at           :datetime
#  quote_approval_policy        :integer          default(0), not null
#

class Status < ApplicationRecord
  include Cacheable
  include Discard::Model
  include Paginable
  include RateLimitable
  include Status::FaspConcern
  include Status::FetchRepliesConcern
  include Status::SafeReblogInsert
  include Status::SearchConcern
  include Status::SnapshotConcern
  include Status::ThreadingConcern
  include Status::Visibility
  include Status::InteractionPolicyConcern
  include Searchable

  # A Moment's backing Status is only a target for reactions; its caption
  # must not surface in search any more than the Moment surfaces in feeds.
  searchable_as :statuses, if: -> { !kronk_moment? }

  def as_json_for_search
    {
      id: id,
      text: text.to_s,
      spoiler_text: spoiler_text.to_s,
      account_id: account_id,
      visibility: visibility,
      created_at: created_at&.to_i,
      kategory_names: tags.pluck(:name),
    }
  end

  MEDIA_ATTACHMENTS_LIMIT = 30

  # How far `thread_root` will walk when a conversation cannot answer. Deeper
  # than any real thread on the instance (the longest is 15) and short enough
  # that a cycle costs nothing.
  MAX_THREAD_WALK = 50

  rate_limit by: :account, family: :statuses

  self.discard_column = :deleted_at

  # If `override_timestamps` is set at creation time, Snowflake ID creation
  # will be based on current time instead of `created_at`
  attr_accessor :override_timestamps

  update_index('statuses', :proper)
  update_index('public_statuses', :proper)

  belongs_to :application, class_name: 'Doorkeeper::Application', optional: true

  belongs_to :account, inverse_of: :statuses
  # Whose profile it was written on, when a Mate posted it there
  # (docs/spaces/profile.md, Posts from Mates). The post is still its
  # author's; the owner can take it off their profile.
  belongs_to :profile_account, class_name: 'Account', optional: true
  belongs_to :in_reply_to_account, class_name: 'Account', optional: true
  belongs_to :conversation, optional: true
  belongs_to :preloadable_poll, class_name: 'Poll', foreign_key: 'poll_id', optional: true, inverse_of: false

  with_options class_name: 'Status', optional: true do
    belongs_to :thread, foreign_key: 'in_reply_to_id', inverse_of: :replies
    belongs_to :reblog, foreign_key: 'reblog_of_id', inverse_of: :reblogs
  end

  has_one :owned_conversation, class_name: 'Conversation', foreign_key: 'parent_status_id', inverse_of: :parent_status, dependent: nil

  has_many :favourites, inverse_of: :status, dependent: :destroy
  has_many :bookmarks, inverse_of: :status, dependent: :destroy
  has_many :reblogs, foreign_key: 'reblog_of_id', class_name: 'Status', inverse_of: :reblog, dependent: :destroy
  has_many :reblogged_by_accounts, through: :reblogs, class_name: 'Account', source: :account
  has_many :replies, foreign_key: 'in_reply_to_id', class_name: 'Status', inverse_of: :thread, dependent: nil
  has_many :mentions, dependent: :destroy, inverse_of: :status
  has_many :mentioned_accounts, through: :mentions, source: :account, class_name: 'Account'
  has_many :media_attachments, dependent: :nullify
  has_many :quotes, foreign_key: 'quoted_status_id', inverse_of: :quoted_status, dependent: :nullify

  # The `dependent` option is enabled by the initial `mentions` association declaration
  has_many :active_mentions, -> { active }, class_name: 'Mention', inverse_of: :status # rubocop:disable Rails/HasManyOrHasOneDependent

  # Those associations are used for the private search index
  has_many :local_mentioned, -> { merge(Account.local) }, through: :active_mentions, source: :account
  has_many :local_favorited, -> { merge(Account.local) }, through: :favourites, source: :account
  has_many :local_reblogged, -> { merge(Account.local) }, through: :reblogs, source: :account
  has_many :local_bookmarked, -> { merge(Account.local) }, through: :bookmarks, source: :account

  has_and_belongs_to_many :tags # rubocop:disable Rails/HasAndBelongsToMany
  has_and_belongs_to_many :krews, join_table: :statuses_krews # rubocop:disable Rails/HasAndBelongsToMany

  # Per-post audience "people layer" (docs/spaces/feed.md (Per-post audience)) — on
  # top of the reach tier, for gated scopes only. `granted_accounts` are added
  # (can see it despite the tier); `excluded_accounts` are removed (can't see
  # it despite the tier). Enforced in StatusPolicy + FanOutOnWriteService.
  has_and_belongs_to_many :granted_accounts, class_name: 'Account', join_table: :status_audience_grants # rubocop:disable Rails/HasAndBelongsToMany
  has_and_belongs_to_many :excluded_accounts, class_name: 'Account', join_table: :status_audience_exclusions # rubocop:disable Rails/HasAndBelongsToMany

  has_one :preview_cards_status, inverse_of: :status, dependent: :delete

  has_one :notification, as: :activity, dependent: :destroy
  has_one :status_stat, inverse_of: :status, dependent: nil
  has_one :poll, inverse_of: :status, dependent: :destroy
  has_one :event, inverse_of: :status, dependent: :nullify
  has_one :trend, class_name: 'StatusTrend', inverse_of: :status, dependent: nil
  has_one :quote, inverse_of: :status, dependent: :destroy
  has_one :proposal, dependent: :nullify, inverse_of: :discussion
  has_one :booth_set, dependent: :nullify, inverse_of: :status
  # A live set's "Tell my feed" post (Booth::Live, its feed card).
  has_one :booth_live, dependent: :nullify, inverse_of: :status
  has_one :question, dependent: :nullify, inverse_of: :status
  has_one :answer, dependent: :nullify, inverse_of: :status
  has_one :huddle_session, dependent: :nullify, inverse_of: :status
  has_one :kosmic_update, dependent: :nullify, inverse_of: :status
  has_one :listing, dependent: :nullify, inverse_of: :status
  has_one :moment, dependent: :nullify, inverse_of: :status
  has_one :trek, dependent: nil, inverse_of: :status # see before_destroy below
  has_one :album, dependent: :nullify, inverse_of: :status
  has_one :album_photo_batch, dependent: :nullify, inverse_of: :status
  has_one :album_photo, dependent: :nullify, inverse_of: :status
  has_one :art_piece, dependent: :nullify, inverse_of: :status
  has_one :chronicle, dependent: :nullify, inverse_of: :status
  has_one :film, dependent: :nullify, inverse_of: :status
  has_one :kar, dependent: :nullify, inverse_of: :status
  has_one :korner_launch, dependent: :nullify, inverse_of: :status
  has_one :library_reflection, dependent: :nullify, inverse_of: :status

  # `post_type`'s column is added by a 2026 migration (add_post_type_to_statuses),
  # but old migrations that instantiate Status (e.g. AddInReplyToAccountIdToStatuses,
  # 2016) load this model before that column exists. Under Rails 8 an enum with no
  # backing column raises unless the attribute type is declared explicitly, which
  # broke the migration-replay CI job. Declaring it here (type + column default)
  # keeps runtime behaviour identical while making the model load column-free.
  attribute :post_type, :integer, default: 0
  enum :post_type, { normal: 0, question: 1, answer: 2, proposal: 3, album_photo: 4, moment: 5, daily_kuestion: 6 }, prefix: :kronk
  # The `question` / `answer` values are retained on the enum only to
  # keep any legacy rows readable; Kuestions v2 uses the dedicated
  # Question + Answer tables (Phase 3a — 2026-07-22 retire).
  #
  # `album_photo` (added 2026-09-03) marks the Status that backs an
  # AlbumPhoto row. Photo Statuses exist so a photo can carry a
  # caption, favourites, replies via the standard status paths — but
  # they must NOT distribute to home timelines (that would spam the
  # feed with one post per photo added, when the album card itself
  # is the correct feed projection). The DistributionWorker guards
  # in PostStatusService skip both fan-out workers for
  # `kronk_album_photo?`, mirroring the existing `kronk_answer?`
  # carve-out (Albutts::PublishPhoto sets this type on create).
  #
  # `moment` (added 2026-09-19) marks the Status that backs a Moment
  # row. Moments deliberately never surface a feed card — they live
  # only in the top-of-Home strip and the Moments korner — but the
  # viewer wants full standard interactions (froth, reply, nudge,
  # edit-for-own). The backing Status carries all that machinery.
  # Distribution is suppressed the same way as `album_photo` so the
  # moment doesn't stream into anyone's home timeline; the strip +
  # /hub/moments remain the only surfaces (Tal 2026-09-19).
  #
  # `daily_kuestion` (added 2026-12-08) marks an ordinary post that answers
  # the day's Kuestion from the post box; its first line is the prompt. It
  # shows in the feed like any post, labelled as a daily Kuestion answer
  # (docs/spaces/kuestions.md, Prompt mode).

  # Post types whose post only backs something a space owns: album photos
  # live on their album, Kuestions answers in Kuestions, Moments in the Home
  # strip and /hub/moments. Their post is there to be frothed and replied
  # to, and is never shown on its own.
  #
  # A space that adds a type like this lists it here and gives it a page in
  # #kronk_page, or a notification about it opens an empty post (Tal
  # 2026-10-15). spec/models/status_kronk_page_spec.rb fails until both are
  # done.
  KRONK_BACKING_POST_TYPES = %w(answer album_photo moment).freeze

  # Never land in a feed or on a profile as their own entry. One predicate
  # so the write gate (PostStatusService, UpdateStatusService) and the
  # read/regen gates (HomeController, FeedManager#populate_home) cannot
  # drift apart; the database feeds (PublicFeed, TagFeed) use the
  # `without_kronk_backing_posts` scope for the same list.
  def kronk_feed_suppressed?
    KRONK_BACKING_POST_TYPES.include?(post_type)
  end

  # Where to see what a backing post stands for. Notifications open it, and
  # the post page sends anyone who lands on the bare post there. nil for a
  # post that shows on its own, or whose owner has gone.
  def kronk_page
    return unless kronk_feed_suppressed?

    if kronk_moment?
      "/hub/moments/#{moment.id}" if moment
    elsif kronk_album_photo?
      "/hub/albutts/albums/#{album_photo.album_id}?photo=#{album_photo.id}" if album_photo
    elsif kronk_answer?
      "/hub/kuestions/answered?k=#{answer.question_id}" if answer
    end
  end

  validates :uri, uniqueness: true, presence: true, unless: :local?
  # A Moment's backing Status carries no media (the Moment owns it, see
  # MomentsController#mint_backing_status!), so an uncaptioned Moment's
  # Status has neither text nor media.
  validates :text, presence: true, unless: -> { with_media? || reblog? || with_quote? || kronk_moment? }
  validates_with StatusLengthValidator
  validates_with DisallowedHashtagsValidator
  validates :reblog, uniqueness: { scope: :account }, if: :reblog?

  accepts_nested_attributes_for :poll

  default_scope { recent.kept }

  scope :recent, -> { reorder(id: :desc) }
  scope :remote, -> { where(local: false).where.not(uri: nil) }
  scope :local,  -> { where(local: true).or(where(uri: nil)) }
  scope :with_accounts, ->(ids) { where(id: ids).includes(:account) }
  scope :without_replies, -> { not_reply }
  # Posts that stand behind something else (an album photo, a Kuestion
  # answer, a Moment; KRONK_BACKING_POST_TYPES) and never show as their own
  # entry in a feed.
  scope :without_kronk_backing_posts, -> { where.not(post_type: KRONK_BACKING_POST_TYPES) }
  scope :not_reply, -> { where(reply: false) }
  scope :only_reblogs, -> { where.not(reblog_of_id: nil) }
  scope :only_polls, -> { where.not(poll_id: nil) }
  scope :without_polls, -> { where(poll_id: nil) }
  scope :not_replying_to_account, ->(account) { where.not(in_reply_to_account: account) }
  scope :without_reblogs, -> { where(statuses: { reblog_of_id: nil }) }
  scope :tagged_with, ->(tag_ids) { joins(:statuses_tags).where(statuses_tags: { tag_id: tag_ids }) }
  scope :not_excluded_by_account, ->(account) { where.not(account_id: account.excluded_from_timeline_account_ids) }
  scope :not_domain_blocked_by_account, ->(account) { account.excluded_from_timeline_domains.blank? ? left_outer_joins(:account) : left_outer_joins(:account).merge(Account.not_domain_blocked_by_account(account)) }
  scope :tagged_with_all, lambda { |tag_ids|
    Array(tag_ids).map(&:to_i).reduce(self) do |result, id|
      result.where(<<~SQL.squish, tag_id: id)
        EXISTS(SELECT 1 FROM statuses_tags WHERE statuses_tags.status_id = statuses.id AND statuses_tags.tag_id = :tag_id)
      SQL
    end
  }
  scope :tagged_with_none, lambda { |tag_ids|
    where('NOT EXISTS (SELECT * FROM statuses_tags forbidden WHERE forbidden.status_id = statuses.id AND forbidden.tag_id IN (?))', tag_ids)
  }

  after_create_commit :trigger_create_webhooks
  after_update_commit :trigger_update_webhooks

  after_create_commit  :increment_counter_caches
  after_destroy_commit :decrement_counter_caches

  after_create_commit :store_uri, if: :local?
  after_create_commit :update_statistics, if: :local?

  before_validation :prepare_contents, if: :local?
  before_validation :set_reblog
  before_validation :set_conversation
  before_validation :set_local

  around_create Mastodon::Snowflake::Callbacks

  after_create :set_poll_id
  after_create :update_conversation

  # The `prepend: true` option below ensures this runs before
  # the `dependent: destroy` callbacks remove relevant records
  before_destroy :unlink_from_conversations!, prepend: true
  # A trek whose post goes is a draft again, not open to every Mate.
  before_destroy { trek&.post_removed! }

  cache_associated :application,
                   :media_attachments,
                   :conversation,
                   :status_stat,
                   :tags,
                   :preloadable_poll,
                   :event,
                   :proposal,
                   quote: { status: { account: [:account_stat, user: :role] } },
                   preview_cards_status: { preview_card: { author_account: [:account_stat, user: :role] } },
                   account: [:account_stat, user: :role],
                   active_mentions: :account,
                   reblog: [
                     :application,
                     :media_attachments,
                     :conversation,
                     :status_stat,
                     :tags,
                     :preloadable_poll,
                     :event,
                     :proposal,
                     quote: { status: { account: [:account_stat, user: :role] } },
                     preview_cards_status: { preview_card: { author_account: [:account_stat, user: :role] } },
                     account: [:account_stat, user: :role],
                     active_mentions: :account,
                   ],
                   thread: :account

  delegate :domain, :indexable?, to: :account, prefix: true

  REAL_TIME_WINDOW = 6.hours

  def cache_key
    "v3:#{super}"
  end

  def to_log_human_identifier
    account.acct
  end

  def to_log_permalink
    ActivityPub::TagManager.instance.uri_for(self)
  end

  def reply?
    !in_reply_to_id.nil? || attributes['reply']
  end

  def local?
    attributes['local'] || uri.nil?
  end

  def in_reply_to_local_account?
    reply? && thread&.account&.local?
  end

  def reblog?
    !reblog_of_id.nil?
  end

  def within_realtime_window?
    created_at >= REAL_TIME_WINDOW.ago
  end

  def verb
    if destroyed?
      :delete
    else
      reblog? ? :share : :post
    end
  end

  def object_type
    reply? ? :comment : :note
  end

  def proper
    reblog? ? reblog : self
  end

  def content
    proper.text
  end

  def target
    reblog
  end

  def preview_card
    preview_cards_status&.preview_card&.tap { |x| x.original_url = preview_cards_status.url }
  end

  def reset_preview_card!
    PreviewCardsStatus.where(status_id: id).delete_all
  end

  def with_media?
    ordered_media_attachments.any?
  end

  def with_quote?
    quote.present?
  end

  def with_preview_card?
    preview_cards_status.present?
  end

  def with_poll?
    preloadable_poll.present?
  end

  def non_sensitive_with_media?
    !sensitive? && with_media?
  end

  def reported?
    @reported ||= account.targeted_reports.unresolved.exists?(['? = ANY(status_ids)', id]) || account.strikes.exists?(['? = ANY(status_ids)', id.to_s])
  end

  def emojis
    return @emojis if defined?(@emojis)

    fields  = [spoiler_text, text]
    fields += preloadable_poll.options unless preloadable_poll.nil?

    @emojis = CustomEmoji.from_text(fields.join(' '), account.domain)
  end

  def ordered_media_attachments
    if ordered_media_attachment_ids.nil?
      # NOTE: sort Ruby-side to avoid hitting the database when the status is
      # not persisted to database yet
      media_attachments.sort_by(&:id)
    else
      map = media_attachments.index_by(&:id)
      ordered_media_attachment_ids.filter_map { |media_attachment_id| map[media_attachment_id] }
    end.take(MEDIA_ATTACHMENTS_LIMIT)
  end

  def replies_count
    status_stat&.replies_count || 0
  end

  def reblogs_count
    status_stat&.reblogs_count || 0
  end

  def favourites_count
    status_stat&.favourites_count || 0
  end

  def quotes_count
    status_stat&.quotes_count || 0
  end

  # Reblogs count received from an external instance
  def untrusted_reblogs_count
    status_stat&.untrusted_reblogs_count unless local?
  end

  # Favourites count received from an external instance
  def untrusted_favourites_count
    status_stat&.untrusted_favourites_count unless local?
  end

  def increment_count!(key)
    if key == :favourites_count && !untrusted_favourites_count.nil?
      update_status_stat!(favourites_count: favourites_count + 1, untrusted_favourites_count: untrusted_favourites_count + 1)
    elsif key == :reblogs_count && !untrusted_reblogs_count.nil?
      update_status_stat!(reblogs_count: reblogs_count + 1, untrusted_reblogs_count: untrusted_reblogs_count + 1)
    else
      update_status_stat!(key => public_send(key) + 1)
    end
  end

  def decrement_count!(key)
    if key == :favourites_count && !untrusted_favourites_count.nil?
      update_status_stat!(favourites_count: [favourites_count - 1, 0].max, untrusted_favourites_count: [untrusted_favourites_count - 1, 0].max)
    elsif key == :reblogs_count && !untrusted_reblogs_count.nil?
      update_status_stat!(reblogs_count: [reblogs_count - 1, 0].max, untrusted_reblogs_count: [untrusted_reblogs_count - 1, 0].max)
    else
      update_status_stat!(key => [public_send(key) - 1, 0].max)
    end
  end

  def trendable?
    if attributes['trendable'].nil?
      account.trendable?
    else
      attributes['trendable']
    end
  end

  def requires_review?
    attributes['trendable'].nil? && account.requires_review?
  end

  def requires_review_notification?
    attributes['trendable'].nil? && account.requires_review_notification?
  end

  class << self
    def favourites_map(status_ids, account_id)
      Favourite.select(:status_id).where(status_id: status_ids).where(account_id: account_id).each_with_object({}) { |f, h| h[f.status_id] = true }
    end

    def bookmarks_map(status_ids, account_id)
      Bookmark.select(:status_id).where(status_id: status_ids).where(account_id: account_id).to_h { |f| [f.status_id, true] }
    end

    def reblogs_map(status_ids, account_id)
      unscoped.select(:reblog_of_id).where(reblog_of_id: status_ids).where(account_id: account_id).each_with_object({}) { |s, h| h[s.reblog_of_id] = true }
    end

    def mutes_map(conversation_ids, account_id)
      ConversationMute.select(:conversation_id).where(conversation_id: conversation_ids).where(account_id: account_id).each_with_object({}) { |m, h| h[m.conversation_id] = true }
    end

    def pins_map(status_ids, account_id)
      StatusPin.select(:status_id).where(status_id: status_ids).where(account_id: account_id).each_with_object({}) { |p, h| h[p.status_id] = true }
    end

    def from_text(text)
      return [] if text.blank?

      text.scan(FetchLinkCardService::URL_PATTERN).map(&:second).uniq.filter_map do |url|
        status = if TagManager.instance.local_url?(url)
                   ActivityPub::TagManager.instance.uri_to_resource(url, Status)
                 else
                   EntityCache.instance.status(url)
                 end

        status&.distributable? ? status : nil
      end
    end
  end

  def status_stat
    super || build_status_stat
  end

  def discard_with_reblogs
    discard_time = Time.current
    Status.unscoped.where(reblog_of_id: id, deleted_at: [nil, deleted_at]).in_batches.update_all(deleted_at: discard_time) unless reblog?
    update_attribute(:deleted_at, discard_time)
  end

  def unlink_from_conversations!
    return unless direct_visibility?

    inbox_owners = mentioned_accounts.local
    inbox_owners += [account] if account.local?

    inbox_owners.each do |inbox_owner|
      AccountConversation.remove_status(inbox_owner, self)
    end
  end

  # The post a thread grew from. A comment's reach is the root's reach
  # (docs/spaces/feed.md (Comments), Tal 2026-09-14: "a comment is visible to anyone
  # the original post is visible to"), so this is what the answer is read off.
  #
  # Conversation first — Mastodon threads every reply under the root's
  # conversation, so it is one indexed lookup. Walking the parent chain is the
  # fallback for anything whose conversation is missing or was stitched by an
  # import, and it is bounded: a cycle or an unusually deep chain returns what
  # it has rather than looping.
  def thread_root
    return self unless reply?

    if conversation_id.present?
      root = Status.find_by(conversation_id: conversation_id, in_reply_to_id: nil)
      return root if root
    end

    current = self
    MAX_THREAD_WALK.times do
      parent = current.thread
      return current if parent.nil?

      current = parent
    end
    current
  end

  private

  def update_status_stat!(attrs)
    return if marked_for_destruction? || destroyed?

    status_stat.update(attrs)
  end

  def store_uri
    update_column(:uri, ActivityPub::TagManager.instance.uri_for(self)) if uri.nil?
  end

  def prepare_contents
    text&.strip!
    spoiler_text&.strip!
  end

  def set_reblog
    self.reblog = reblog.reblog if reblog? && reblog.reblog?
  end

  def set_poll_id
    update_column(:poll_id, poll.id) if association(:poll).loaded? && poll.present?
  end

  def set_conversation
    self.thread = thread.reblog if thread&.reblog?

    self.reply = !(in_reply_to_id.nil? && thread.nil?) unless reply

    if reply? && !thread.nil?
      self.in_reply_to_account_id = carried_over_reply_to_account_id
      self.conversation_id        = thread.conversation_id if conversation_id.nil?
    elsif conversation_id.nil?
      build_conversation
    end
  end

  def update_conversation
    return if reply?

    conversation.update!(parent_status: self, parent_account: account) if conversation && conversation.parent_status.nil?
  end

  def carried_over_reply_to_account_id
    if thread.account_id == account_id && thread.reply?
      thread.in_reply_to_account_id
    else
      thread.account_id
    end
  end

  def set_local
    self.local = account.local?
  end

  def update_statistics
    return unless distributable?

    ActivityTracker.increment('activity:statuses:local')
  end

  def increment_counter_caches
    return if direct_visibility?

    # A hidden post is not one of the author's posts, so it isn't counted as one.
    account&.increment_count!(:statuses_count) unless kronk_feed_suppressed?
    reblog&.increment_count!(:reblogs_count) if reblog?
    # Every comment counts, not just public ones: a Mates or Orbit post's
    # comment section loads only when its count says it has comments.
    thread&.increment_count!(:replies_count) if in_reply_to_id.present?
  end

  def decrement_counter_caches
    return if direct_visibility? || new_record?

    account&.decrement_count!(:statuses_count) unless kronk_feed_suppressed?
    reblog&.decrement_count!(:reblogs_count) if reblog?
    thread&.decrement_count!(:replies_count) if in_reply_to_id.present?
  end

  def trigger_create_webhooks
    TriggerWebhookWorker.perform_async('status.created', 'Status', id) if local?
  end

  def trigger_update_webhooks
    TriggerWebhookWorker.perform_async('status.updated', 'Status', id) if local?
  end
end
