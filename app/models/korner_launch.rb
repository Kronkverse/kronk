# frozen_string_literal: true

# A korner that has gone live on the Hub, and the post that announced it
# (docs/spaces/hub.md, New on the Hub). Kronk::KornerLaunches makes them.
class KornerLaunch < ApplicationRecord
  belongs_to :status, optional: true, inverse_of: :korner_launch

  validates :korner_slug, presence: true, uniqueness: true

  def manifest
    Kronk::KornerRegistry.find(korner_slug)
  end
end
