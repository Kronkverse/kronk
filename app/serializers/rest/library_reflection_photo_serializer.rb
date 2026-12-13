# frozen_string_literal: true

# One photo on a Library reflection.
class REST::LibraryReflectionPhotoSerializer < ActiveModel::Serializer
  attributes :id, :position, :url

  def id
    object.id.to_s
  end

  def url
    object.rendered_url
  end
end
