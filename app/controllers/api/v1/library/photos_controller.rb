# frozen_string_literal: true

# A book's photos (docs/spaces/library.md, Photos): the uploads of whoever
# added the book, kept with their reflection so they are seen by whoever can
# see that reflection, and shown as the book's, never under the reflection.
# The composer offers them only when adding a book. Not refused here for a
# reflection on a book already there: a book someone else keeps private is
# quietly joined, and a refusal would tell the writer it exists.
class Api::V1::Library::PhotosController < Api::BaseController
  before_action -> { doorkeeper_authorize! :write, :'write:statuses' }
  before_action :require_user!

  def create
    reflection = LibraryReflection.find(params[:reflection_id])
    authorize_writer!(reflection)

    media = MediaAttachment.find(params.expect(photo: [:media_id])[:media_id])
    position = (reflection.photos.maximum(:position) || -1) + 1
    photo = reflection.photos.create!(media_attachment: media, position: position)

    render json: photo, serializer: REST::LibraryReflectionPhotoSerializer, status: 201
  rescue ActiveRecord::RecordInvalid => e
    render json: { error: e.record.errors.full_messages.to_sentence }, status: 422
  end

  def destroy
    photo = LibraryReflectionPhoto.find(params[:id])
    authorize_writer!(photo.reflection)
    photo.destroy!
    render_empty
  end

  private

  def authorize_writer!(reflection)
    raise Mastodon::NotPermittedError unless reflection.account_id == current_account.id
  end
end
