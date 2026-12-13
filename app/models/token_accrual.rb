# frozen_string_literal: true

# The part of a member's daily-Koin shares that has not yet reached a whole
# Koin, in millionths. Each time it passes a million, a whole Koin moves into
# their balance and the remainder stays here. Written only by Kronk::DailyKoin.
class TokenAccrual < ApplicationRecord
  belongs_to :account

  validates :micro, numericality: { greater_than_or_equal_to: 0, only_integer: true }
end
