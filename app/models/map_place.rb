# frozen_string_literal: true

# Map — a Place: an exact spot with a name and an address. It is Map's
# linkable record, the thing a location Konnects to (decisions.md,
# 2026-10-23, "Map Places: location is a Konnection"): an event, a kar or a
# listing links to the Place instead of carrying a location of its own.
#
# **A Place is seen by its Kustodians, and by whoever can see something a
# Kustodian Konnected it to.** Its maker is its first Kustodian, and any
# Kustodian can invite more (MapPlaceKustodian; decisions.md, 2026-12-22,
# for Sites). It has no audience of its own: a Place linked from a
# Mates-only party is seen by that party's Mates, one linked from a public
# event by every member, and one with no such Konnections by its Kustodians
# alone. A link someone who isn't a Kustodian makes to it doesn't widen it
# (decisions.md, 2026-10-27): a Mate who can see Alice's home can't open it
# to everyone by Konnecting a public record of theirs. A Place whose
# Kustodians are all suspended or gone is seen by nobody; while one is
# still here it stays as it was. Kustodians look after it: they edit and
# delete it, and decide what it links out to. Anyone who can see it can
# Konnect their own things to it.
class MapPlace < ApplicationRecord
  include Kronk::AttachmentSource

  self.attachment_source_slug = 'map'

  NAME_MAX = 120
  ADDRESS_MAX = 500

  # How many Places a list reads before checking each one, so a crowded
  # map can't make one request check thousands.
  SCAN_LIMIT = 1000

  belongs_to :account, optional: true
  has_many :kustodianships, class_name: 'MapPlaceKustodian', inverse_of: :map_place, dependent: :delete_all

  # Its maker is its first Kustodian.
  after_create :add_maker_as_kustodian

  attr_writer :maker_konnections, :kustodian_ids

  validates :name, presence: true, length: { maximum: NAME_MAX }
  validates :address, length: { maximum: ADDRESS_MAX }, allow_blank: true
  validates :latitude, presence: true, numericality: { greater_than_or_equal_to: -90, less_than_or_equal_to: 90 }
  validates :longitude, presence: true, numericality: { greater_than_or_equal_to: -180, less_than_or_equal_to: 180 }

  normalizes :name, with: ->(value) { value.strip }
  normalizes :address, with: ->(value) { value.strip.presence }

  # Places inside a box. A box that crosses the antimeridian (west > east)
  # is the two boxes either side of it.
  scope :within, lambda { |south:, west:, north:, east:|
    lat = where(latitude: south..north)
    west <= east ? lat.where(longitude: west..east) : lat.where(longitude: west..).or(lat.where(longitude: ..east))
  }

  # A name or an address containing `query`.
  scope :matching, lambda { |query|
    pattern = "%#{sanitize_sql_like(query.to_s.strip)}%"
    where(arel_table[:name].matches(pattern)).or(where(arel_table[:address].matches(pattern)))
  }

  # The SQL half of who sees a Place: the ones `viewer` looks after, and
  # the ones with a Konnection one of its Kustodians made (who is still
  # here), whose other ends `visible_to?` then checks one by one. It narrows
  # what's read; it doesn't decide.
  scope :made_or_konnected, lambda { |viewer|
    links = KornerAttachment.arel_table
    keepers = MapPlaceKustodian.arel_table
    here = MapPlaceKustodian.accepted
                            .where(keepers[:map_place_id].eq(arel_table[:id]))
                            .where(keepers[:account_id].eq(links[:created_by_account_id]))
                            .where.not(account_id: Account.where.not(suspended_at: nil).select(:id))
                            .arel.exists
    by_keeper = KornerAttachment.where(here)
    to_place = by_keeper.where(target_slug: 'map').where(links[:target_id].eq(arel_table[:id])).arel.exists
    from_place = by_keeper.where(source_slug: 'map').where(links[:source_id].eq(arel_table[:id])).arel.exists
    mine = MapPlaceKustodian.accepted.where(account_id: viewer.id).select(:map_place_id)
    where(id: mine).or(where(to_place)).or(where(from_place))
  }

  # Up to `limit` of `scope`'s Places that `viewer` may see, in the scope's
  # order. Who sees a linked event or album (Mates, Orbit, a Krew, an
  # invite) has no SQL form, so this reads at most SCAN_LIMIT rows through
  # `made_or_konnected` and checks them with `select_visible`.
  def self.visible_among(scope, viewer, limit:)
    return [] if viewer.nil?

    select_visible(scope.merge(made_or_konnected(viewer)).limit(SCAN_LIMIT).to_a, viewer).first(limit)
  end

  # The `places` `viewer` may see, in order (preload_konnections first, so
  # the check costs a few queries for the list, not a few per Place).
  def self.select_visible(places, viewer)
    return [] if viewer.nil?

    preload_konnections(places).select { |place| place.visible_to?(viewer) }
  end

  # Fills each of `places` with its Kustodians who are still here and the
  # Konnections they made, and loads the records at those links' other
  # ends: one query for the Kustodians, one for the links and one per korner
  # (KornerAttachment.preload_records).
  def self.preload_konnections(places)
    places = Array(places)
    return places if places.empty?

    keepers = kustodians_by_place(places)
    places.each { |place| place.kustodian_ids = keepers.fetch(place.id, []) }
    links = konnections_by_place(places)
    KornerAttachment.preload_records(links.values.flatten)
    places.each { |place| place.maker_konnections = links.fetch(place.id, []) }
  end

  # Each of `places`' accepted Kustodians who are still here (not suspended,
  # not gone), by Place id.
  def self.kustodians_by_place(places)
    ids = Array(places).map(&:id)
    return {} if ids.empty?

    MapPlaceKustodian.accepted.where(map_place_id: ids).joins(:account)
                     .merge(Account.where(suspended_at: nil))
                     .pluck(:map_place_id, :account_id)
                     .group_by(&:first).transform_values { |rows| rows.map(&:last) }
  end

  # The Konnections that count toward each of `places`' visibility, either
  # way, by Place id: only links one of its Kustodians made.
  def self.konnections_by_place(places)
    keepers = places.to_h { |place| [place.id, place.kustodian_ids] }.reject { |_, ids| ids.empty? }
    return {} if keepers.empty?

    ids = keepers.keys
    KornerAttachment.where(target_slug: 'map', target_id: ids)
                    .or(KornerAttachment.where(source_slug: 'map', source_id: ids))
                    .where(created_by_account_id: keepers.values.flatten.uniq)
                    .group_by { |link| link.target_slug == 'map' ? link.target_id : link.source_id }
                    .to_h { |place_id, place_links| [place_id, place_links.select { |link| keepers[place_id].include?(link.created_by_account_id) }] }
  end

  # Its Kustodians, or anyone who can see something one of them Konnected
  # it to (as Kronk::KornerRecords decides for that record's korner), while
  # one of them is still here.
  def visible_to?(viewer)
    return false if viewer.nil?
    # kustodian_ids, not kustodian?, so a list doesn't ask once per Place.
    return true if kustodian_ids.include?(viewer.id)
    return false if kustodian_ids.empty?

    maker_konnections.any? do |link|
      other = link.target_slug == 'map' ? link.source_record : link.target_record
      !other.is_a?(MapPlace) && Kronk::KornerRecords.visible?(other, viewer)
    end
  end

  # Whether `account` looks after it: an accepted Kustodian.
  def kustodian?(account)
    return false if account.nil?

    kustodianships.accepted.exists?(account_id: account.id)
  end

  # Its accepted Kustodians who are still here; preload_konnections fills
  # it for a list.
  def kustodian_ids
    @kustodian_ids ||= self.class.kustodians_by_place([self]).fetch(id, [])
  end

  # The Konnections that count toward who sees it (those its Kustodians
  # made; named for the maker, its first); preload_konnections fills it.
  def maker_konnections
    @maker_konnections ||= self.class.konnections_by_place([self]).fetch(id, [])
  end

  def reload(*)
    remove_instance_variable(:@maker_konnections) if defined?(@maker_konnections)
    remove_instance_variable(:@kustodian_ids) if defined?(@kustodian_ids)
    super
  end

  # How the Konnect picker searches Places (`GET /api/v1/attachments/
  # candidates?korner=map`): by name or address, not name alone.
  def self.attachment_search(query)
    matching(query)
  end

  # The line under a Place's name in the Konnect picker.
  def attachment_subtitle
    address
  end

  private

  def add_maker_as_kustodian
    kustodianships.create!(account: account, accepted_at: created_at) if account
  end
end
