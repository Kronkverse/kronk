# frozen_string_literal: true

# Kustodians look after a Place (Kommons "Sites", Tal 2026-12-21;
# decisions.md 2026-12-22): its maker first, then whoever a Kustodian
# invites and who accepts. Each existing Place's maker becomes its first
# Kustodian here.
class CreateMapPlaceKustodians < ActiveRecord::Migration[8.1]
  def up
    create_table :map_place_kustodians do |t|
      t.references :map_place, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :account, null: false, foreign_key: { on_delete: :cascade }
      t.references :invited_by_account, foreign_key: { to_table: :accounts, on_delete: :nullify }, index: false
      t.datetime :accepted_at
      t.timestamps
    end
    add_index :map_place_kustodians, [:map_place_id, :account_id], unique: true

    # Only inserts into the table made just above, so nothing else waits on it.
    safety_assured do
      execute <<~SQL.squish
        INSERT INTO map_place_kustodians (map_place_id, account_id, accepted_at, created_at, updated_at)
        SELECT id, account_id, created_at, NOW(), NOW() FROM map_places WHERE account_id IS NOT NULL
      SQL
    end
  end

  def down
    drop_table :map_place_kustodians
  end
end
