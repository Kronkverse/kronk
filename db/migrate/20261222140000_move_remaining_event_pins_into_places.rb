# frozen_string_literal: true

# An event is on the Map only through a Place (decisions.md, 2026-12-22):
# its own old `location_url` no longer makes a pin. So, as
# MoveLocationPinsIntoMapPlaces did on 2026-10-23, every event that still has
# an OpenStreetMap pin and no Place of its host's gets one, made and linked
# by its host, with its host as the Place's Kustodian. An event already
# linked to a Place is skipped, so a re-run does nothing. The old column
# stays. Rolling back leaves the rows: they can't be told from Places
# people made.
class MoveRemainingEventPinsIntoPlaces < ActiveRecord::Migration[8.1]
  class MigrationPlace < ApplicationRecord
    self.table_name = 'map_places'
  end

  class MigrationAttachment < ApplicationRecord
    self.table_name = 'korner_attachments'
  end

  class MigrationKustodian < ApplicationRecord
    self.table_name = 'map_place_kustodians'
  end

  PINNED_PLACE = 'Pinned place'

  def up
    select_rows(<<~SQL.squish).each { |id, account_id, name, url| move(id, account_id, name, parse_osm_url(url)) }
      SELECT e.id, e.account_id, e.location_name, e.location_url
      FROM events e
      WHERE e.location_url IS NOT NULL AND e.location_url <> ''
      ORDER BY e.id
    SQL
  end

  def down; end

  private

  def move(id, account_id, label, coords)
    return unless account_id && coords && valid_coords?(coords)
    return if MigrationAttachment.exists?(source_slug: 'kalendar', source_id: id, target_slug: 'map')
    return if MigrationAttachment.exists?(source_slug: 'map', target_slug: 'kalendar', target_id: id)

    name = label.to_s.strip.presence&.truncate(120) || PINNED_PLACE
    place = MigrationPlace.find_or_create_by!(account_id: account_id, name: name, latitude: coords[:lat].round(6), longitude: coords[:lng].round(6)) do |p|
      p.address = label.to_s.strip.presence
    end
    MigrationKustodian.find_or_create_by!(map_place_id: place.id, account_id: account_id) { |k| k.accepted_at = Time.now.utc }

    MigrationAttachment.create!(
      source_slug: 'kalendar', source_id: id, target_slug: 'map', target_id: place.id,
      kind: 'link', created_by_account_id: account_id
    )
  end

  def valid_coords?(coords)
    coords[:lat].finite? && coords[:lng].finite? && coords[:lat].between?(-90, 90) && coords[:lng].between?(-180, 180)
  end

  # A frozen copy of Kronk::OsmPin's two shapes, so this migration doesn't
  # move when that does: `?mlat=<lat>&mlon=<lng>`, or `#map=<zoom>/<lat>/<lng>`.
  def parse_osm_url(raw)
    uri = URI.parse(raw.to_s)
    query = uri.query.to_s.split('&').filter_map { |kv| kv.split('=', 2) if kv.include?('=') }.to_h
    return { lat: query['mlat'].to_f, lng: query['mlon'].to_f } if query['mlat'].present? && query['mlon'].present?

    match = uri.fragment.to_s.match(%r{map=[\d.]+/(-?[\d.]+)/(-?[\d.]+)})
    match ? { lat: match[1].to_f, lng: match[2].to_f } : nil
  rescue URI::InvalidURIError
    nil
  end
end
