# frozen_string_literal: true

# Trimmed shape of a Chronicle for timeline embedding on the shared
# Status. Mirrors REST::ArtPieceSummarySerializer.
class REST::ChronicleSummarySerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :slug, :title, :kind, :visibility, :excerpt

  attribute :owner_acct
  attribute :cover_url

  def id
    object.id.to_s
  end

  # Longer excerpt for the feed card than the full serializer's — the
  # card is the primary discoverability surface for long-form writing,
  # so a bigger taste helps a reader decide whether to tap through.
  def excerpt
    object.excerpt(length: 360)
  end

  def owner_acct
    object.owner.acct
  end

  # The card's picture: the Kronikle's cover, else its first picture, as its
  # directory tile shows, else its Series' cover. Nil when it has none.
  def cover_url
    media = object.cover_media_attachment || object.pictures.first || object.series&.cover_media_attachment
    url = media&.file&.url(:small)
    url.present? ? full_asset_url(url) : nil
  end
end
