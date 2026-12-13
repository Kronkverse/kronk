# frozen_string_literal: true

# Cinema films, Library books, Art pieces, Kars, Kronikles and Wachuneed
# brands get a slug from their title (a brand's name), like albums, events
# and listings (Kronk::NamedLink, decisions.md 2026-10-22):
# /hub/cinema/beach-day, not /hub/cinema/4. Numbers keep opening them.
class NameFilmsBooksAndMore < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  # The words each korner already uses as a page at the same depth (the
  # model's named_link_reserved), so a film called "Mine" is mine-1. The
  # fallback is what Kronk::NamedLink uses for a title with no letters.
  TABLES = {
    films: { fallback: 'film', reserved: %w(composer mine mates settings) },
    library_books: { fallback: 'library-book', reserved: %w(composer all mine mates settings) },
    art_pieces: { fallback: 'art-piece', reserved: [] },
    kars: { fallback: 'kar', reserved: %w(composer mine mates settings) },
    chronicles: { fallback: 'chronicle', reserved: %w(composer mine mates series settings) },
    wachuneed_brands: { fallback: 'wachuneed-brand', reserved: [], column: :name },
  }.freeze

  def up
    TABLES.each do |table, rules|
      add_column table, :slug, :string unless column_exists?(table, :slug)
      fill(table, **rules)

      # Every row was just filled, and these tables hold hundreds of rows at
      # most, so the NOT NULL scan is instant.
      safety_assured { change_column_null table, :slug, false }
      add_index table, :slug, unique: true, algorithm: :concurrently unless index_exists?(table, :slug)
    end
  end

  def down
    TABLES.each_key do |table|
      remove_index table, :slug, if_exists: true
      remove_column table, :slug, if_exists: true
    end
  end

  private

  def fill(table, fallback:, reserved:, column: :title)
    model = Class.new(ApplicationRecord) { self.table_name = table }
    taken = model.where.not(slug: nil).pluck(:slug).to_set
    model.where(slug: nil).find_each do |record|
      base = record[column].to_s.parameterize.slice(0, 194).delete_suffix('-')
      base = fallback if base.blank?
      candidate = base.match?(/\A\d+\z/) || reserved.include?(base) ? "#{base}-1" : base
      n = 1
      candidate = "#{base}-#{n += 1}" while taken.include?(candidate)
      taken << candidate
      record.update_columns(slug: candidate)
    end
  end
end
