# frozen_string_literal: true

# Library books (docs/spaces/library.md). A book has no audience of its
# own: every list and page here is built from the reflections the viewer
# can see, and a book with none is not found.
#
#   GET /api/v1/library/books?scope=all|mine|mates  the directory
#   GET /api/v1/library/books?q=dispossesed         the composer's matches
#   GET /api/v1/library/books/:id                   a book's page
class Api::V1::Library::BooksController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:statuses' }
  before_action :require_user!

  DEFAULT_LIMIT = 24
  MAX_LIMIT = 60
  SCOPES = %w(all mine mates).freeze
  # How many of the newest reflections (or search hits) are checked one by
  # one for the viewer, as Kronk::KornerRecords.findable does.
  WINDOW = 200

  def index
    book_ids = params[:q].present? ? matching_book_ids(params[:q].to_s) : directory_book_ids
    visible = visible_reflections_by_book(book_ids)
    books = LibraryBook.where(id: visible.keys).index_by(&:id)
    ordered = book_ids.uniq.filter_map { |id| books[id] if visible.key?(id) }.first(limit)

    render json: ordered, each_serializer: REST::LibraryBookSerializer, visible: visible
  end

  def show
    book = LibraryBook.by_link!(params[:id])
    visible = visible_reflections_by_book([book.id])
    raise ActiveRecord::RecordNotFound unless visible.key?(book.id)

    render json: book, serializer: REST::LibraryBookSerializer, visible: visible, with_reflections: true
  end

  private

  # Books in the order their newest reflection in the scope came in.
  def directory_book_ids
    scope = LibraryReflection.recent
    case params[:scope].to_s.presence_in(SCOPES)
    when 'mine'
      scope = scope.where(account_id: current_account.id)
    when 'mates'
      scope = scope.where(account_id: current_account.mates.select(:id))
    end
    reflections = scope.includes(:status).limit(WINDOW).to_a
    LibraryReflection.select_visible(reflections, current_account).map(&:library_book_id)
  end

  # Kronk Search first, which forgives typos ("dispossesed"); when it has
  # nothing (no index, Meilisearch down, or a development box running the
  # null adapter) a plain match on title or author.
  def matching_book_ids(query)
    ids = Kronk::Search.adapter.search(type: :library_books, query: query, viewer: current_account).map { |hit| hit[:id].to_i }
    return ids if ids.any?

    pattern = "%#{LibraryBook.sanitize_sql_like(query.squish)}%"
    LibraryBook.where('title ILIKE :pattern OR author ILIKE :pattern', pattern: pattern)
               .order(updated_at: :desc).limit(WINDOW).pluck(:id)
  end

  # { book_id => [the reflections on it the viewer can see, newest first] },
  # only for books with at least one.
  def visible_reflections_by_book(book_ids)
    reflections = LibraryReflection.where(library_book_id: book_ids.uniq.first(WINDOW))
                                   .includes(:book, :status, :account, photos: :media_attachment)
                                   .recent.to_a
    LibraryReflection.select_visible(reflections, current_account).group_by(&:library_book_id)
  end

  def limit
    params.fetch(:limit, DEFAULT_LIMIT).to_i.clamp(1, MAX_LIMIT)
  end
end
