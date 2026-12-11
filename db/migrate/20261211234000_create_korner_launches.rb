# frozen_string_literal: true

# One row per korner that has gone live on the Hub (docs/spaces/hub.md, New
# on the Hub). `status_id` is the post that announced it; korners that were
# already live when this was first switched on are recorded without one, so
# they are never announced.
class CreateKornerLaunches < ActiveRecord::Migration[8.1]
  def change
    create_table :korner_launches do |t|
      t.string :korner_slug, null: false
      t.references :status, null: true, foreign_key: { on_delete: :nullify }, index: { unique: true, where: 'status_id IS NOT NULL' }
      t.datetime :launched_at, null: false
      t.timestamps
      t.index :korner_slug, unique: true
    end
  end
end
