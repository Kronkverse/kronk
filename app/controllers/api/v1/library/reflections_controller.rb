# frozen_string_literal: true

# Library reflections (docs/spaces/library.md, Composer). One per person per
# book; a second one on the same book is refused with the first's id and
# its book's, so the composer can open it for editing instead.
#
# Create takes `book_id` (a book the writer can see) or `book: { title,
# author }` (found by its match key, even one only others can see, or
# made), and the reach control's `visibility`, `krew_ids`,
# `audience_grant_ids` and `audience_exclude_ids`, which go onto its feed
# post: that post is its audience. Reach is fixed once posted.
class Api::V1::Library::ReflectionsController < Api::BaseController
  before_action -> { doorkeeper_authorize! :write, :'write:statuses' }
  before_action :require_user!
  before_action :set_reflection, only: [:update, :destroy]

  class AlreadyReflected < StandardError
    attr_reader :reflection

    def initialize(reflection)
      @reflection = reflection
      super()
    end
  end

  def create
    reflection = ApplicationRecord.transaction do
      book = find_or_make_book
      existing = book.reflections.find_by(account_id: current_account.id)
      raise AlreadyReflected, existing if existing

      book.reflections.create!(reflection_params.merge(account: current_account))
    end

    # Outside the transaction: PostStatusService must not run inside one.
    ::Library::PublishReflection.new(
      reflection,
      visibility: params[:visibility],
      krew_ids: params[:krew_ids],
      audience_grant_ids: params[:audience_grant_ids],
      audience_exclude_ids: params[:audience_exclude_ids]
    ).call

    render json: reflection.reload, serializer: REST::LibraryReflectionSerializer, status: 201
  rescue AlreadyReflected => e
    render json: { error: 'already_reflected', reflection_id: e.reflection.id.to_s, book_id: e.reflection.library_book_id.to_s }, status: 422
  rescue ActiveRecord::RecordInvalid => e
    render json: { error: e.record.errors.full_messages.to_sentence }, status: 422
  rescue ActiveRecord::RecordNotUnique
    render json: { error: 'already_reflected' }, status: 422
  end

  def update
    if @reflection.update(reflection_params)
      render json: @reflection.reload, serializer: REST::LibraryReflectionSerializer
    else
      render json: { error: @reflection.errors.full_messages.to_sentence }, status: 422
    end
  end

  # Its feed post goes with it (as a Map trek's does), and its book too if
  # it was the last reflection on it.
  def destroy
    status = @reflection.status
    @reflection.destroy!
    RemoveStatusService.new.call(status) if status
    render_empty
  end

  private

  def set_reflection
    @reflection = LibraryReflection.find(params[:id])
    raise Mastodon::NotPermittedError unless @reflection.account_id == current_account.id
  end

  def find_or_make_book
    if params[:book_id].present?
      book = LibraryBook.find(params[:book_id])
      raise ActiveRecord::RecordNotFound unless book.visible_to?(current_account)

      book
    else
      fields = params.expect(book: [:title, :author])
      LibraryBook.find_or_make!(title: fields[:title], author: fields[:author])
    end
  end

  def reflection_params
    params.fetch(:reflection, {}).permit(:body, :lendable)
  end
end
