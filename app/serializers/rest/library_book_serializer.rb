# frozen_string_literal: true

# A Library book, as one viewer sees it: its cover, count and (on its page)
# reflections come only from the reflections they can see, passed in as
# `visible:` (an array of them), so nothing counts what they can't
# (docs/spaces/library.md, Where you see it). `reflectors` are the faces of
# who reflected, newest first, from the same reflections: the first few,
# with `reflection_count` saying how many in all.
class REST::LibraryBookSerializer < ActiveModel::Serializer
  include RoutingHelper

  # One more than a face row shows, so it can draw six rather than "+1".
  REFLECTORS_SHOWN = 6

  attributes :id, :slug, :title, :author, :reflection_count, :reflectors, :cover_url, :created_at, :updated_at

  has_many :reflections, serializer: REST::LibraryReflectionSerializer, if: -> { instance_options[:with_reflections] }

  # On its page: every photo of the book the viewer can see, the cover
  # first. They come from reflections, never shown under one.
  attribute :photos, if: -> { instance_options[:with_reflections] }

  def id
    object.id.to_s
  end

  def reflection_count
    visible.size
  end

  # The accounts come loaded with the reflections (BooksController).
  def reflectors
    visible.first(REFLECTORS_SHOWN).map do |reflection|
      account = reflection.account
      {
        id: account.id.to_s,
        acct: account.pretty_acct,
        display_name: account.display_name.presence || account.username,
        avatar: full_asset_url(account.avatar_static_url),
      }
    end
  end

  # The newest photo the viewer can see on it, or nil (a title card).
  def cover_url
    visible.each do |reflection|
      url = reflection.photos.ordered.first&.rendered_url
      return url if url
    end
    nil
  end

  def reflections
    visible
  end

  def photos
    visible.flat_map { |reflection| reflection.photos.ordered.to_a }
           .filter_map { |photo| (url = photo.rendered_url) && { id: photo.id.to_s, url: url } }
  end

  private

  def visible
    Array(instance_options[:visible]&.fetch(object.id, nil))
  end
end
