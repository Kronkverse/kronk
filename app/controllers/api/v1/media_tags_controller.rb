# frozen_string_literal: true

class Api::V1::MediaTagsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :read, :'read:statuses' }, only: [:index]
  before_action -> { doorkeeper_authorize! :write, :'write:statuses' }, only: [:create, :destroy]
  before_action :require_user!
  before_action :set_media_attachment

  # Who is tagged in a photo is only for people who can see the photo.
  def index
    return render json: { error: 'Record not found' }, status: 404 unless media_visible?

    render json: @media_attachment.media_tags.includes(:account),
           each_serializer: REST::MediaTagSerializer
  end

  def create
    tagged_account = Account.find_by(id: params[:account_id])
    return render json: { error: 'Account not found' }, status: 422 if tagged_account.nil?
    # Only yourself or one of your Mates (Tal 2026-10-29, as with @mentions;
    # docs/spaces/feed.md, Mentions). Tags made before stay.
    return render json: { error: I18n.t('kronk.media_tags.mates_only') }, status: 422 unless taggable?(tagged_account)

    status = @media_attachment.status
    is_owner = @media_attachment.account_id == current_account.id

    if status.present?
      # Anyone who can see the post can tag in it. StatusPolicy#show? is
      # the canonical visibility check — handles public/unlisted (anyone),
      # private (owner + followers + mentions), direct (owner + mentions).
      return render json: { error: 'Forbidden' }, status: 403 unless StatusPolicy.new(current_account, status).show?
      # The person tagged must be able to see it too: the tag's notification
      # carries the photo.
      return render json: { error: I18n.t('kronk.media_tags.cannot_see') }, status: 422 unless StatusPolicy.new(tagged_account, status).show?
    else
      # Unattached media (in-compose, before the post is created):
      # only the uploader can tag.
      return render json: { error: 'Forbidden' }, status: 403 unless is_owner
    end

    return render json: { error: 'Already tagged' }, status: 422 if @media_attachment.media_tags.exists?(account_id: tagged_account.id)

    tag = @media_attachment.media_tags.create!(
      account: tagged_account,
      created_by_account: current_account,
      x: params.fetch(:x, 0.5).to_f.clamp(0.0, 1.0),
      y: params.fetch(:y, 0.5).to_f.clamp(0.0, 1.0)
    )

    begin
      NotifyService.new.call(tag.account, :media_tag, tag) if status.present? && tag.account_id != current_account.id
    rescue => e
      Rails.logger.warn "MediaTag notification failed: #{e.message}"
    end

    render json: tag, serializer: REST::MediaTagSerializer
  rescue ActiveRecord::RecordInvalid => e
    render json: { error: e.record.errors.full_messages.first }, status: 422
  end

  def destroy
    tag = @media_attachment.media_tags.find_by!(account_id: params[:id])
    authorize tag, :destroy?
    tag.destroy!
    head 200
  end

  private

  def taggable?(account)
    account.id == current_account.id || current_account.mate?(account)
  end

  def set_media_attachment
    @media_attachment = MediaAttachment.find(params[:medium_id])
  rescue ActiveRecord::RecordNotFound
    not_found
  end

  # A post's photo: whoever can see the post. A Moment's photo: whoever can
  # see the Moment. Anything else not on a post: its uploader, and whoever
  # is tagged in it.
  def media_visible?
    return true if @media_attachment.account_id == current_account.id
    return StatusPolicy.new(current_account, @media_attachment.status).show? if @media_attachment.status.present?

    moment = Moment.find_by(media_attachment_id: @media_attachment.id)
    return moment.visible_to?(current_account) if moment

    @media_attachment.media_tags.exists?(account_id: current_account.id)
  end
end
