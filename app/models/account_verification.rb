# frozen_string_literal: true

# "verifier has verified verified", on one layer (docs/spaces/profile.md,
# Verification). Tal, 2026-12-11: the levels are layers, not counts.
#
#   kronk     — a Mate tapped Verify on their profile. A purple tick.
#   anthemos  — the two bumped Anthemos phones, both signing. A glaucous
#               tick, which replaces the purple.
#
# One verification on a layer is enough for its tick. A verifier can
# withdraw theirs; the row stays, marked, and verifying again renews it.
class AccountVerification < ApplicationRecord
  LAYERS = %w(kronk anthemos).freeze

  belongs_to :verifier_account, class_name: 'Account'
  belongs_to :verified_account, class_name: 'Account'
  belongs_to :in_person_bump, optional: true, inverse_of: :verifications

  validates :layer, inclusion: { in: LAYERS }

  scope :active, -> { where(withdrawn_at: nil) }

  def withdraw!
    update!(withdrawn_at: Time.current) if withdrawn_at.nil?
  end

  # A Mate's Verify on the Kronk layer, made fresh or renewed.
  def self.verify!(verifier, verified)
    row = find_or_initialize_by(verifier_account: verifier, verified_account: verified, layer: 'kronk')
    row.update!(verified_at: Time.current, withdrawn_at: nil)
    row
  end

  # Both directions of a bump on the Anthemos layer, made fresh or renewed.
  def self.record_bump!(bump)
    [[bump.reader_account_id, bump.card_account_id], [bump.card_account_id, bump.reader_account_id]].each do |verifier_id, verified_id|
      row = find_or_initialize_by(verifier_account_id: verifier_id, verified_account_id: verified_id, layer: 'anthemos')
      row.update!(in_person_bump: bump, verified_at: bump.bumped_at, withdrawn_at: nil)
    end
  end
end
