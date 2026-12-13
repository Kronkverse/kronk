# frozen_string_literal: true

# A Library reflection on its feed post: the book, the first photo and the
# start of the text. The card opens the book's page.
class REST::LibraryReflectionSummarySerializer < ActiveModel::Serializer
  EXCERPT = 280

  attributes :id, :book_id, :book_slug, :title, :author, :excerpt, :cover_url, :lendable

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

  def title
    object.book.title
  end

  def author
    object.book.author
  end

  def excerpt
    object.body.to_s.truncate(EXCERPT, separator: ' ').presence
  end

  def cover_url
    object.photos.ordered.first&.rendered_url
  end
end
