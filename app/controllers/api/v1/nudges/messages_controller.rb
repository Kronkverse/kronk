# frozen_string_literal: true

# Nudges::ConversationMessage REST controller. Text/media send +
# tombstone-and-410 deletion (author-only) per
# docs/spaces/nudges.md (Nudges spec) non-negotiables.
#
#   POST   /api/v1/nudges/conversations/:conversation_id/messages
#   DELETE /api/v1/nudges/conversations/:conversation_id/messages/:id
class Api::V1::Nudges::MessagesController < Api::BaseController
  before_action -> { doorkeeper_authorize! :write, :'write:notifications' }
  before_action :require_user!
  before_action :set_conversation
  before_action :authorize_participant!
  before_action :reject_if_expired!
  before_action :set_message, only: [:destroy]

  def create
    body = params[:body].to_s.strip
    # Accept both `media_attachment_id` (singular, back-compat with Phase
    # 1i) and `media_attachment_ids` (plural, new). Merge, dedup, cap
    # enforced in the model.
    media_ids = Array(params[:media_attachment_ids])
    media_ids << params[:media_attachment_id] if params[:media_attachment_id].present?
    media_ids = media_ids.map(&:to_s).compact_blank.uniq

    if body.blank? && media_ids.empty?
      render json: { error: 'body_or_attachment_required' }, status: :unprocessable_entity
      return
    end

    return unless validate_media_ownership!(media_ids)
    return render(json: { error: 'not_mates' }, status: 403) unless may_start?

    # A first message let through by a listing carries that listing, so the
    # poster sees what it is about (docs/spaces/wachuneed.md, Enquiries).
    body = with_listing_link(body, @enquiry_listing) if @enquiry_listing
    # Ask to borrow, likewise, carries the book (docs/spaces/library.md).
    body = with_book_link(body, @borrow_reflection) if @borrow_reflection

    message = @conversation.messages.create!(
      author_account: current_account,
      body: body.presence,
      media_attachment_ids: media_ids
    )

    render json: message, serializer: REST::Nudges::MessageSerializer, scope: current_account, status: 201
  end

  # Author-only soft delete. The row stays (id claimed, no reuse);
  # the serializer redacts body/media/reactions past this point. A
  # subsequent DELETE on the same id returns 410.
  def destroy
    return render json: { error: 'gone' }, status: 410 if @message.tombstoned?
    return render json: { error: 'forbidden' }, status: 403 unless @message.author_account_id == current_account.id

    @message.tombstone!
    render json: @message, serializer: REST::Nudges::MessageSerializer, scope: current_account
  end

  private

  def set_conversation
    @conversation = Nudges::Conversation.find(params[:conversation_id])
  end

  # Only Mates can start a Mate chat (docs/spaces/nudges.md (Nudges spec)
  # § Concept). conversations#create enforces that when the chat is opened;
  # this holds the same line for an empty Mate chat that already exists
  # between two people who are not Mates. A chat that has messages carries
  # on if they stop being Mates, but not past a block.
  #
  # A non-Mate may send the first message when they can see the other's
  # shop, or, when the message carries a listing of theirs (`listing_id`),
  # when they can see that listing (docs/spaces/wachuneed.md, Who can see it),
  # or when the other is open to collab in the Booth (docs/spaces/booth.md,
  # Open to collab). That listing is kept in
  # @enquiry_listing so the message can carry its link.
  def may_start?
    return true unless @conversation.mate?

    other = @conversation.other_account_for(current_account)
    # A block either way closes the chat, however long it has run.
    return false if other.present? && (other.blocking?(current_account) || current_account.blocking?(other))
    return true if @conversation.messages.exists?
    return false if other.nil?
    return true if current_account.mate?(other)

    # Ask to borrow: who can see that lendable reflection decides.
    if params[:library_reflection_id].present?
      @borrow_reflection = LibraryReflection.borrow_ask_from(params[:library_reflection_id], sender: current_account, lender: other)
      return @borrow_reflection.present?
    end
    return ListingShop.messageable?(other, sender: current_account) || BoothCollab.messageable?(other, sender: current_account) if params[:listing_id].blank?

    # About a listing, who can see the listing decides, as when opening.
    @enquiry_listing = Listing.enquiry_from(params[:listing_id], sender: current_account, poster: other)
    @enquiry_listing.present?
  end

  def with_listing_link(body, listing)
    link = "#{root_url}hub/wachuneed/listings/#{listing.slug}"
    return body if body.include?(link)

    [body.presence, link].compact.join("\n\n")
  end

  def with_book_link(body, reflection)
    link = "#{root_url}hub/library/#{reflection.library_book_id}"
    return body if body.include?(link)

    [body.presence, link].compact.join("\n\n")
  end

  def set_message
    @message = @conversation.messages.find(params[:id])
  end

  def authorize_participant!
    return if @conversation.participant?(current_account)

    render json: { error: 'not_found' }, status: 404
  end

  def reject_if_expired!
    return unless @conversation.expired?

    render json: { error: 'gone' }, status: 410
  end

  # Guard against attaching someone else's upload. Every id in `ids`
  # must be an uncommitted MediaAttachment belonging to the current
  # account (status_id nil). Returns true on success, false + renders
  # the error response otherwise.
  def validate_media_ownership!(ids)
    return true if ids.empty?

    valid_count = MediaAttachment.where(id: ids, account_id: current_account.id, status_id: nil).count
    return true if valid_count == ids.size

    render json: { error: 'media_not_found' }, status: :unprocessable_entity
    false
  end
end
