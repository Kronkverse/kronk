# frozen_string_literal: true

# A Library reflection, as its book's page lists it. Only ever serialized
# for someone who can see it (the controllers filter first).
class REST::LibraryReflectionSerializer < ActiveModel::Serializer
  attributes :id, :book_id, :book_slug, :body, :lendable, :visibility, :status_id, :created_at, :updated_at

  attribute :is_owner do
    current_user&.account_id == object.account_id
  end

  belongs_to :account, serializer: REST::AccountSerializer
  has_many :photos, serializer: REST::LibraryReflectionPhotoSerializer

  def id
    object.id.to_s
  end

  def book_id
    object.library_book_id.to_s
  end

  # Its book's page is reached by the book's name (Kronk::NamedLink).
  def book_slug
    object.book.slug
  end

  def status_id
    object.status_id&.to_s
  end

  def photos
    object.photos.ordered
  end
end
