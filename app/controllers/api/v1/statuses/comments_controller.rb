# frozen_string_literal: true

# DELETE /api/v1/statuses/:status_id/comment
#
# Delete your own comment (Kommons "Edit comment", Tal 2026-12-21;
# docs/design.md). One nobody has replied to is deleted as any post is.
# One with replies stays in its place, so the replies under it keep their
# thread: its words, earlier versions, pictures and link card go, and it
# shows as "This comment has been removed" (`comment_removed_at`).
class Api::V1::Statuses::CommentsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write, :'write:statuses' }
  before_action :require_user!

  def destroy
    @status = Status.where(account: current_account).find(params[:status_id])
    return render json: { error: 'Only a comment can be removed here' }, status: :unprocessable_entity if @status.in_reply_to_id.nil?

    authorize @status, :destroy?

    if Status.exists?(in_reply_to_id: @status.id)
      remove_keeping_replies
      render json: @status, serializer: REST::StatusSerializer
    else
      delete
    end
  end

  private

  def remove_keeping_replies
    Status.transaction do
      @status.edits.destroy_all
      @status.media_attachments.destroy_all
      @status.preview_cards_status&.destroy
      # Past the text validation on purpose: an empty comment is the point.
      @status.update_columns(text: '', spoiler_text: '', ordered_media_attachment_ids: nil, edited_at: nil, comment_removed_at: Time.now.utc)
    end
  end

  # As Api::V1::StatusesController#destroy.
  def delete
    @status.discard_with_reblogs
    StatusPin.find_by(status: @status)&.destroy
    @status.account.statuses_count = @status.account.statuses_count - 1
    json = render_to_body json: @status, serializer: REST::StatusSerializer, source_requested: true

    RemovalWorker.perform_async(@status.id, { 'redraft' => false })

    render json: json
  end
end
