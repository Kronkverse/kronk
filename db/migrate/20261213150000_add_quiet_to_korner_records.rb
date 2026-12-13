# frozen_string_literal: true

# Me is quiet, not hidden (decisions.md, 2026-12-13): a korner record set
# to Me from now on shows on its owner's profile, in no feed. Older Me
# records stay their owner's alone, so the choice is kept per record.
class AddQuietToKornerRecords < ActiveRecord::Migration[8.1]
  TABLES = %i(albums art_pieces booth_lives chronicles films kars listings listing_shops).freeze

  def change
    TABLES.each { |table| add_column table, :quiet, :boolean, default: false, null: false }
  end
end
