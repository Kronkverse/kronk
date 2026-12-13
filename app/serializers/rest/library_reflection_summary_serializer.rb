# frozen_string_literal: true

# A Library reflection on its feed post: the book, its cover and the start
# of the text. The card opens the book's page.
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

  # The book's cover as this viewer sees it: this reflection's photo when it
  # added the book, or else the one of whoever added it, when the viewer can
  # see their reflection (docs/spaces/library.md, Photos).
  def cover_url
    own = object.photos.ordered.first&.rendered_url
    return own if own

    others = LibraryReflection.where(library_book_id: object.library_book_id)
                              .where.not(id: object.id)
                              .where(id: LibraryReflectionPhoto.select(:library_reflection_id))
                              .includes(:status).order(:id).to_a
    LibraryReflection.select_visible(others, current_user&.account).first&.photos&.ordered&.first&.rendered_url
  end
end
