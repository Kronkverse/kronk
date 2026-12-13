# frozen_string_literal: true

# The daily Koin (docs/spaces/kommons.md, Koin and backing).
#
# - token_releases: one row per day a Koin was released, so a day can only
#   be released once.
# - token_accruals: each member's share of those releases that has not yet
#   reached a whole Koin, in millionths. The ledger itself stays in whole
#   Koin: a share lands in it one Koin at a time.
class CreateTokenReleases < ActiveRecord::Migration[8.0]
  def change
    create_table :token_releases do |t|
      t.date :released_on, null: false
      t.bigint :pool_micro, null: false
      t.integer :holders, null: false
      t.bigint :through_transaction_id, null: false, default: 0
      t.timestamps
    end
    add_index :token_releases, :released_on, unique: true

    create_table :token_accruals do |t|
      t.references :account, null: false, foreign_key: { on_delete: :cascade }, index: { unique: true }
      t.bigint :micro, null: false, default: 0
      t.timestamps
    end
  end
end
