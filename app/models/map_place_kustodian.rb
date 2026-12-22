# frozen_string_literal: true

# Someone who looks after a Place (decisions.md, 2026-12-22): they change it
# and its Site, invite more Kustodians and decide what it links out to, and
# what they Konnect it to counts toward who sees it. Invited by another
# Kustodian, one until they accept (`accepted_at`).
class MapPlaceKustodian < ApplicationRecord
  belongs_to :map_place
  belongs_to :account
  belongs_to :invited_by_account, class_name: 'Account', optional: true

  scope :accepted, -> { where.not(accepted_at: nil) }
  scope :invited, -> { where(accepted_at: nil) }

  validates :account_id, uniqueness: { scope: :map_place_id }

  def accepted?
    accepted_at.present?
  end
end
