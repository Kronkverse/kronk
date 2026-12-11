# frozen_string_literal: true

module Account::Associations
  extend ActiveSupport::Concern

  included do
    # Core associations
    with_options dependent: :destroy do
      # Association where account owns record
      with_options inverse_of: :account do
        has_many :account_moderation_notes
        has_many :account_pins
        has_many :account_warnings
        has_many :aliases, class_name: 'AccountAlias'
        has_many :bookmarks
        has_many :conversations, class_name: 'AccountConversation'
        has_many :custom_filters
        has_many :booth_sets
        has_many :events
        has_many :favourites
        has_many :featured_tags, -> { includes(:tag) }
        has_many :list_accounts
        has_many :instance_moderation_notes
        has_many :media_attachments
        has_many :media_tags, dependent: :destroy
        has_many :tagged_in_media, through: :media_tags, source: :media_attachment
        has_many :mentions
        has_many :migrations, class_name: 'AccountMigration'
        has_many :notification_permissions
        has_many :notification_requests
        has_many :notifications
        has_many :owned_lists, class_name: 'List'
        has_many :polls
        has_many :report_notes
        has_many :reports
        has_many :scheduled_statuses
        has_many :status_pins
        has_many :statuses
        has_many :generated_annual_reports

        has_one :deletion_request, class_name: 'AccountDeletionRequest'
        has_many :drafts, inverse_of: :account, dependent: :delete_all
        has_one :follow_recommendation_suppression
        has_one :notification_policy
        has_one :statuses_cleanup_policy, class_name: 'AccountStatusesCleanupPolicy'
        has_one :user
      end

      # Association where account is targeted by record
      with_options foreign_key: :target_account_id, inverse_of: :target_account do
        has_many :strikes, class_name: 'AccountWarning'
        has_many :targeted_moderation_notes, class_name: 'AccountModerationNote'
        has_many :targeted_reports, class_name: 'Report'
      end
    end

    # Status records pinned by the account
    has_many :pinned_statuses, -> { reorder(status_pins: { created_at: :desc }) }, through: :status_pins, class_name: 'Status', source: :status

    # Account records endorsed (pinned) by the account
    has_many :endorsed_accounts, through: :account_pins, class_name: 'Account', source: :target_account

    # List records the account has been added to (not owned by the account)
    has_many :lists, through: :list_accounts

    # Account record where account has been migrated
    belongs_to :moved_to_account, class_name: 'Account', optional: true

    # Tag records applied to account
    has_and_belongs_to_many :tags # rubocop:disable Rails/HasAndBelongsToMany

    # FollowRecommendation for account (surfaced via view)
    has_one :follow_recommendation, inverse_of: :account, dependent: nil

    # BulkImport records owned by account
    has_many :bulk_imports, inverse_of: :account, dependent: :delete_all

    # Korner tune-outs — presence of a row means the account has opted
    # out of that korner. Absence is the default (tuned in). Cascade
    # delete rather than destroy — no callbacks to run.
    has_many :korner_tune_outs, inverse_of: :account, dependent: :delete_all

    # Per-korner "seen" plumbing behind unread badges (Kronk::KornerSeen).
    # content_views = per-item seen-set; seen_markers = per-korner baseline.
    # Cascade delete — no callbacks to run.
    has_many :korner_content_views, inverse_of: :account, dependent: :delete_all
    has_many :korner_seen_markers, inverse_of: :account, dependent: :delete_all

    # Korner records that hold a MediaAttachment directly rather than through
    # a Status. `DeleteAccountService#purge_korner_media_owners!` walks these
    # before it purges the account's media, because their foreign keys refuse
    # a delete that would leave them dangling. `destroy`, not `delete_all`, so
    # each row's own cleanup runs.
    has_many :booth_sets, inverse_of: :account, dependent: :destroy
    has_many :booth_samples, inverse_of: :account, dependent: :destroy
    has_many :booth_sample_packs, inverse_of: :account, dependent: :destroy
    has_many :moments, inverse_of: :account, dependent: :destroy

    # Per-account Hub grid ordering — absence of rows falls back to the
    # default (tune-in popularity per Kronk::TuneInCounts).
    has_many :user_hub_orders, inverse_of: :account, dependent: :delete_all

    # Krew memberships (§Krews). Cascade delete rather than destroy, so a
    # deleted account doesn't send every Krew a "left" nudge. delete_all
    # skips the member_count counter cache, so the seats go back first
    # (release_krew_seats, below); without it the counts only ever rose.
    before_destroy :release_krew_seats, prepend: true
    has_many :krew_memberships, inverse_of: :account, dependent: :delete_all
    has_many :krews, through: :krew_memberships

    # Kuestions v2: an account has answers (one per question), and can
    # be the creator of questions. Cascade delete on account destroy.
    has_many :answers, inverse_of: :account, dependent: :delete_all
    has_many :created_questions, class_name: 'Question', foreign_key: :created_by_account_id, dependent: :destroy, inverse_of: :created_by_account

    # Wachuneed listings + offers made by this account.
    has_many :listings, inverse_of: :account, dependent: :destroy
    has_many :listing_offers, foreign_key: :offerer_id, inverse_of: :offerer, dependent: :destroy

    # Albutts — albums this account owns + individual photo
    # contributions they've made. Both cascade destroy: an owned album
    # goes with the account, and their contributions go with them.
    has_many :owned_albums, class_name: 'Album', foreign_key: :owner_id, inverse_of: :owner, dependent: :destroy
    has_many :album_photo_contributions, class_name: 'AlbumPhoto', foreign_key: :contributor_id, inverse_of: :contributor, dependent: :destroy

    # Art — physical works this account owns. Single-author korner, so
    # there's no `contributor` counterpart to Albutts's split.
    has_many :owned_art_pieces, class_name: 'ArtPiece', foreign_key: :owner_id, inverse_of: :owner, dependent: :destroy
    has_one :art_portfolio, dependent: :destroy

    # Kronikles — long-form written works this account owns. Single-
    # author, so there's no `contributor` counterpart to Albutts's split.
    has_many :owned_chronicles, class_name: 'Chronicle', foreign_key: :owner_id, inverse_of: :owner, dependent: :destroy
    has_many :owned_chronicle_series, class_name: 'ChronicleSeries', foreign_key: :owner_id, inverse_of: :owner, dependent: :destroy

    # Cinema — short films this account owns. Same single-author shape.
    has_many :owned_films, class_name: 'Film', foreign_key: :owner_id, inverse_of: :owner, dependent: :destroy

    # Karporn — car posts this account owns. Same single-author shape.
    has_many :owned_kars, class_name: 'Kar', foreign_key: :owner_id, inverse_of: :owner, dependent: :destroy

    # Library — this account's reflections on books (one per book).
    has_many :library_reflections, inverse_of: :account, dependent: :destroy

    # Kollection — apps this account keeps. The app belongs to Kronk, so
    # it stays when its keeper goes (docs/spaces/kollection.md).
    has_many :kept_kollection_apps, class_name: 'KollectionApp', foreign_key: :keeper_id, inverse_of: :keeper, dependent: :nullify

    # Moments — ephemeral photo/video posts this account has shared
    # (MomentsController#create builds through `current_account.moments`).
    # Cascade destroy: a Moment goes with its author.
    has_many :moments, inverse_of: :account, dependent: :destroy

    # Sectioned profile ordering (§Profile) — every account has a
    # baseline `timeline` section on signup.
    has_many :profile_sections, inverse_of: :account, dependent: :destroy

    # Identity content on the Me tab (About me / Interests / Values / …).
    # Users start with zero cards; the composer creates them on demand.
    has_many :profile_cards, inverse_of: :account, dependent: :destroy
  end

  private

  def release_krew_seats
    Krew.where(id: krew_memberships.select(:krew_id)).update_all('member_count = GREATEST(member_count - 1, 0)')
  end
end
