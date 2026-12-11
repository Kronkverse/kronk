# frozen_string_literal: true

# Verification (docs/spaces/profile.md, Verification), in two layers:
#
#   kronk     — a Mate taps Verify on your profile: "I know this is really
#               them". A purple tick.
#   anthemos  — you and they touched your Anthemos phones together, and both
#               phones signed it. A glaucous tick, which replaces the purple.
#
#   in_person_bumps        — the evidence of one bump: who, when, the nonce,
#                            both public keys as they were, both signatures.
#                            Kept so the bump can become a credential the
#                            member holds (step 3 of the plan), even after a
#                            phone is unlinked.
#   account_verifications  — one row per verifier, person and layer ("A has
#                            verified B on Kronk"); an Anthemos one points at
#                            its bump. Withdrawing marks it, not deletes it.
class CreateAccountVerifications < ActiveRecord::Migration[8.1]
  def change
    create_table :in_person_bumps do |t|
      t.references :reader_account, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.references :card_account, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.string :nonce, null: false
      t.datetime :bumped_at, null: false
      t.text :reader_public_key, null: false
      t.text :card_public_key, null: false
      t.text :reader_signature, null: false
      t.text :card_signature, null: false
      t.datetime :created_at, null: false
      t.index :nonce, unique: true
    end

    create_table :account_verifications do |t|
      t.references :verifier_account, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.references :verified_account, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.string :layer, null: false
      t.references :in_person_bump, null: true, foreign_key: { on_delete: :cascade }
      t.datetime :verified_at, null: false
      t.datetime :withdrawn_at
      t.timestamps
      t.index [:verifier_account_id, :verified_account_id, :layer], unique: true, name: 'index_account_verifications_on_pair_and_layer'
    end
  end
end
