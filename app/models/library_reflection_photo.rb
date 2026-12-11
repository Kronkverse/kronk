# frozen_string_literal: true

# A photo on a Library reflection: the writer's own upload, in order. The
# same shape as KarPhoto.
class LibraryReflectionPhoto < ApplicationRecord
  include Kronk::OwnUploads

  belongs_to :reflection, class_name: 'LibraryReflection', foreign_key: :library_reflection_id, inverse_of: :photos
  belongs_to :media_attachment, optional: true

  owns_uploads :media_attachment, owner: :owner_id

  scope :ordered, -> { order(position: :asc, created_at: :asc) }

  def owner_id
    reflection&.account_id
  end

  def rendered_url
    return media_attachment.file.url(:original) if media_attachment&.file.present?
    return media_attachment.remote_url if media_attachment && media_attachment.remote_url.present?

    nil
  end
end
