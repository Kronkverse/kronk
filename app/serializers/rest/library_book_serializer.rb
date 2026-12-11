# frozen_string_literal: true

# A Library book, as one viewer sees it: its cover, count and (on its page)
# reflections come only from the reflections they can see, passed in as
# `visible:` (an array of them), so nothing counts what they can't
# (docs/spaces/library.md, Where you see it).
class REST::LibraryBookSerializer < ActiveModel::Serializer
  attributes :id, :title, :author, :reflection_count, :cover_url, :created_at, :updated_at

  has_many :reflections, serializer: REST::LibraryReflectionSerializer, if: -> { instance_options[:with_reflections] }

  def id
    object.id.to_s
  end

  def reflection_count
    visible.size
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

  private

  def visible
    Array(instance_options[:visible]&.fetch(object.id, nil))
  end
end
