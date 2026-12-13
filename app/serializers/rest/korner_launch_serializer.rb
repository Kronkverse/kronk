# frozen_string_literal: true

# A korner's launch, on the post that announces it (docs/spaces/hub.md, New
# on the Hub): what the card shows, read from the korner's manifest so it
# says what the korner says about itself.
class REST::KornerLaunchSerializer < ActiveModel::Serializer
  attributes :slug, :name, :tagline, :blurb, :url

  def slug
    object.korner_slug
  end

  def name
    manifest&.name || object.korner_slug
  end

  def tagline
    manifest&.tagline.presence || manifest&.purpose
  end

  # The manifest's `launch.blurb`, kept for exactly this (decisions.md,
  # 2026-12-11, New on the Hub).
  def blurb
    manifest&.launch.is_a?(Hash) ? manifest.launch['blurb'] : nil
  end

  def url
    "/hub/#{object.korner_slug}"
  end

  private

  def manifest
    @manifest ||= object.manifest
  end
end
