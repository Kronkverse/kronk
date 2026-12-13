# frozen_string_literal: true

# A single contribution to an album. As of 2026-07-31, an AlbumPhoto is
# a thin join between an `Album` and a `Status` — the Status is the
# authoritative record of the photo's caption, media, favourites, and
# reply thread. This lets an album photo behave like any other post
# (hashtag/mention parsing, edit history, alt text, mates-scoped
# visibility) without duplicating the machinery locally.
#
# Attribution lives on `contributor_id`, kept alongside the Status's
# own `account_id`. The two are the same account by construction; the
# denormal is retained because the earlier `AlbumPhoto` shape had it
# and the Kommons Directory + notifier code paths already read it.
#
# The old `media_attachment_id`, `external_url`, and `caption` columns
# remain on the table for one release so a follow-up migration can
# backfill and drop them; they are no longer written to and the model
# ignores them. Read paths pull everything through `status`.
class AlbumPhoto < ApplicationRecord
  belongs_to :album, inverse_of: :photos
  belongs_to :contributor, class_name: 'Account'
  belongs_to :status, class_name: 'Status', optional: true, inverse_of: :album_photo
  # The "added photos" feed post this photo went out in, if any.
  belongs_to :batch, class_name: 'AlbumPhotoBatch', optional: true, inverse_of: :photos

  scope :chronological, -> { order(created_at: :asc) }
  scope :newest, -> { order(created_at: :desc) }
  # Legacy AlbumPhoto rows created before the 2026-07-31 Status-backed
  # refactor have `status_id = NULL`. They can't be interacted with
  # (no froth, no thread, no rendered media through Status) and would
  # crash Status-assuming client code. Serializers filter through this
  # scope so those rows stay hidden until a follow-up migration drops
  # them.
  scope :with_status, -> { where.not(status_id: nil) }

  # Everything REST::StatusSerializer reads off a photo's post, so that it
  # is fetched once for the album and not once per photo: the post's own
  # parts, and every korner card a post can carry (a photo carries none,
  # but the serializer looks).
  POST_PARTS = [
    :application, :status_stat, :tags, :preloadable_poll, :krews, :quote, :preview_cards_status,
    :event, :proposal, :booth_set, :booth_live, :listing, :trek, :question, :album, :album_photo_batch, :art_piece, :chronicle, :film, :kar, :library_reflection, :korner_launch,
    { media_attachments: :media_tags, account: [:account_stat, { user: :role }], active_mentions: :account }
  ].freeze

  # An album's photos as its page shows them, oldest first.
  scope :for_display, -> { with_status.chronological.preload(contributor: [:account_stat, { user: :role }], status: POST_PARTS) }

  before_destroy :destroy_status!, prepend: true

  # Photos added close together, by one person.
  BURST_GAP = 10.minutes

  # How an album shows its photos: the newest additions first, each burst
  # in the order it was added (Kommons proposal "New Photos"). A burst is
  # one person's photos with no gap of BURST_GAP between them, so a new
  # album's arranged order, or twenty photos added at once, reads as it was
  # arranged, while photos added later come above. Takes photos oldest
  # first (`chronological`).
  def self.newest_bursts_first(photos)
    photos.slice_when { |a, b| a.contributor_id != b.contributor_id || b.created_at - a.created_at > BURST_GAP }.to_a.reverse.flatten
  end

  after_commit :publish_new_photo_event, on: :create
  # A feed post whose photos have all been deleted goes too.
  after_destroy_commit :drop_empty_batch

  # The URL clients render. Prefers the Status's first media
  # attachment; falls back to nothing (a Status without media is a
  # valid but rare shape — the composer refuses to create one).
  # The small rendition, for grids and covers: the original is only worth
  # fetching one at a time, in the lightbox or as a download.
  def thumb_url
    media = status&.media_attachments&.first
    return media.file.url(:small) if media&.file.present? && media.image?

    rendered_url
  end

  def rendered_url
    media = status&.media_attachments&.first
    return media.file.url(:original) if media&.file.present?
    return media.remote_url if media && media.remote_url.present?

    nil
  end

  # Caption reads through Status so callers don't have to. Nil when the
  # status is missing (defensive; the join should always be populated
  # after the 2026-07-31 refactor).
  def caption
    status&.text
  end

  private

  # Destroying the photo destroys its backing status. Prepending it
  # runs before the `dependent: :nullify` cascade on Status's has_one
  # would otherwise leave a bare status behind.
  def destroy_status!
    status&.destroy
  end

  def drop_empty_batch
    return if batch_id.nil?

    AlbumPhotoBatch.where(id: batch_id).find_each do |batch|
      batch.destroy unless batch.photos.exists?
    end
  end

  # albutts.album.new_photo — a new contribution has landed. The
  # `initializers/nudges_event_bus.rb` fan-out subscriber picks this
  # up and delivers a nudge to every fellow contributor via the
  # Mate-gated router (docs/spaces/albutts.md §Notifications).
  def publish_new_photo_event
    Kronk::KornerEvents.publish(
      'albutts.album.new_photo',
      actor_account_id: contributor_id,
      album_id: album_id,
      photo_id: id
    )
  end
end
