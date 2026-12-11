# frozen_string_literal: true

# One NFC bump between two Anthemos phones (docs/spaces/profile.md,
# Verification): the evidence that both people were there. Both phones signed
#
#   "kronk-bump-v1\n<reader link id>\n<card link id>\n<reader account id>\n<card account id>\n<nonce>\n<bumped at, epoch seconds>"
#
# with the keys Kronk knows for them (AnthemosLink). The public keys are
# copied here as they were, so the bump still proves itself after a phone is
# unlinked, and can later become a credential the member holds.
class InPersonBump < ApplicationRecord
  KIND = 'kronk-bump-v1'
  # How far the bump's time may sit from Kronk's clock: two phones' clocks
  # and a slow network, not a bump made yesterday and posted today.
  WINDOW = 2.minutes

  belongs_to :reader_account, class_name: 'Account'
  belongs_to :card_account, class_name: 'Account'
  has_many :verifications, class_name: 'AccountVerification', dependent: :delete_all, inverse_of: :in_person_bump

  validates :nonce, presence: true, uniqueness: true, length: { in: 16..128 }
  validates :bumped_at, :reader_public_key, :card_public_key, :reader_signature, :card_signature, presence: true

  def self.message_parts(reader_link, card_link, nonce, bumped_at)
    [KIND, reader_link.id, card_link.id, reader_link.account_id, card_link.account_id, nonce, bumped_at.to_i]
  end
end
