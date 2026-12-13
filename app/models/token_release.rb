# frozen_string_literal: true

# One day's release of the daily Koin: how much was shared (in millionths of
# a Koin: the day's one Koin plus whatever members gave back since the last
# release) and among how many holders. Written only by Kronk::DailyKoin.
# `through_transaction_id` is the newest ledger row it had seen, so the next
# release knows which give-backs are still to share out.
class TokenRelease < ApplicationRecord
  validates :released_on, presence: true, uniqueness: true
end
