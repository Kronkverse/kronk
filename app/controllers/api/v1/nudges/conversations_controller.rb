# frozen_string_literal: true

# Nudges::Conversation REST controller — powers the messenger shell at
# /nudges. Scoped to the current account: a conversation is visible if
# the account is one of its participants. Ordered most-recent-first.
#
# Only Mates can start a conversation (#create); see
# docs/spaces/nudges.md (Nudges spec) § Concept. The current account only sees
# conversations they're a participant in.
class Api::V1::Nudges::ConversationsController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:notifications' }, only: [:index, :show, :members]
  before_action -> { doorkeeper_authorize! :write, :'write:notifications' }, only: [:create, :read, :leave, :mute, :unmute, :accept_invite, :decline_invite]
  before_action :require_user!

  # The only things someone with a pending Krew-chat invite can do.
  INVITE_ACTIONS = %w(accept_invite decline_invite).freeze
  before_action :set_conversation, only: [:show, :members, :read, :leave, :mute, :unmute, :accept_invite, :decline_invite]
  before_action :authorize_participant!, only: [:show, :members, :read, :leave, :mute, :unmute, :accept_invite, :decline_invite]
  before_action :reject_if_expired!, only: [:show, :members, :read, :leave, :mute, :unmute, :accept_invite, :decline_invite]

  DEFAULT_LIMIT = 40
  MAX_LIMIT     = 80
  STREAM_LIMIT  = 100

  def index
    conversations = Nudges::Conversation
                    .for_account(current_account)
                    .active
                    .listable
                    .recent
                    .limit([params.fetch(:limit, DEFAULT_LIMIT).to_i, MAX_LIMIT].min)

    render json: conversations, each_serializer: REST::Nudges::ConversationSerializer,
           scope: current_account
  end

  # `?before=<iso8601>` returns the next STREAM_LIMIT items older than
  # the cursor — powers the sidebar's "Load older" affordance. Without
  # `before` the conversation header is included; with it, only the
  # incremental page is returned.
  def show
    if params[:before].present?
      before = parse_before(params[:before])
      return render(json: { error: 'bad_before' }, status: 400) unless before

      render json: { stream: interleaved_stream(@conversation, before: before) }
    else
      render json: {
        conversation: REST::Nudges::ConversationSerializer.new(@conversation, scope: current_account).as_json,
        stream: interleaved_stream(@conversation),
      }
    end
  end

  # Who's in the chat, for its Members list in chat settings (Kommons, 2026-11-26).
  def members
    render json: @conversation.member_accounts, each_serializer: REST::AccountSerializer
  end

  # Open (find-or-create) a Mate conversation with a target account.
  # Powers the new-chat pencil in the sidebar. Both parties must be
  # Mates (mutual follows) — the same gate the router enforces. The
  # target account cannot be the current account.
  def create
    target = Account.find_by(id: params[:account_id])
    return render(json: { error: 'account_not_found' }, status: 404) unless target
    return render(json: { error: 'cannot_chat_with_self' }, status: :unprocessable_entity) if target.id == current_account.id
    # A seller whose shop this sender can see has invited the message, and
    # so has a poster whose listing (`listing_id`, from "Message the
    # poster") they can see (docs/spaces/wachuneed.md, Who can see it).
    return render(json: { error: 'not_mates' }, status: 403) unless may_open_with?(target)

    conversation = Nudges::Conversation.mate_between!(current_account, target)
    render json: conversation, serializer: REST::Nudges::ConversationSerializer, scope: current_account
  end

  def read
    up_to = params[:up_to_message_id].to_i
    @conversation.mark_read!(current_account, up_to.positive? ? up_to : @conversation.messages.maximum(:id))
    render json: @conversation.reload, serializer: REST::Nudges::ConversationSerializer, scope: current_account
  end

  # Leave a Krew conversation. Removes the account's
  # ConversationMembership + underlying KrewMembership so they exit
  # the Krew entirely. Krew-only — Mate has no "leave" (the two are
  # locked together by definition; deletion of the pair is a
  # different concern).
  def leave
    unless @conversation.group?
      render json: { error: 'mate_conversations_cannot_be_left' }, status: :unprocessable_entity
      return
    end

    ActiveRecord::Base.transaction do
      @conversation.memberships.where(account_id: current_account.id).destroy_all
      @conversation.krew&.leave!(current_account)
    end

    head 204
  end

  # Mute a Krew conversation for the current account: it stays visible
  # in the sidebar (dimmed) but stops driving unread badges. Krew-only;
  # a Mate mute is effectively unfollowing, which is a different flow.
  def mute
    set_muted!(true)
  end

  def unmute
    set_muted!(false)
  end

  # POST /api/v1/nudges/conversations/:id/accept_invite — accept a Krew-chat
  # request: join the Krew and activate the membership.
  def accept_invite
    membership = @conversation.memberships.find_by(account_id: current_account.id)
    return render(json: { error: 'no_pending_invite' }, status: 404) unless membership&.pending?

    ActiveRecord::Base.transaction do
      @conversation.krew&.krew_memberships&.find_or_create_by!(account: current_account) do |m|
        m.role = 'member'
        m.source = 'invite'
      end
      membership.update!(accepted_at: Time.current)
    end

    render json: @conversation.reload, serializer: REST::Nudges::ConversationSerializer, scope: current_account
  end

  # POST /api/v1/nudges/conversations/:id/decline_invite — dismiss a pending
  # Krew-chat request (drops the pending membership; no Krew join).
  def decline_invite
    @conversation.memberships.where(account_id: current_account.id).pending.destroy_all
    render json: { ok: true }
  end

  private

  # Mates = mutual follow. Mirrors Nudges::EventRouter#mates? — the
  # Nudges privacy stance per docs/spaces/nudges.md (Nudges spec) § Concept.
  # An enquiry about a listing goes by who can see that listing, whatever
  # the shop's reach: each is its own.
  # A musician open to collab in the Booth has invited a first message from
  # anyone (docs/spaces/booth.md, Open to collab).
  # Ask to borrow on a lendable Library reflection goes by who can see that
  # reflection (docs/spaces/library.md, Ask to borrow).
  def may_open_with?(target)
    return true if mates?(current_account, target)
    return Listing.enquiry_from(params[:listing_id], sender: current_account, poster: target).present? if params[:listing_id].present?
    return LibraryReflection.borrow_ask_from(params[:library_reflection_id], sender: current_account, lender: target).present? if params[:library_reflection_id].present?

    ListingShop.messageable?(target, sender: current_account) || BoothCollab.messageable?(target, sender: current_account)
  end

  def mates?(one, two)
    Follow.exists?(account: one, target_account: two) &&
      Follow.exists?(account: two, target_account: one)
  end

  def set_muted!(value)
    unless @conversation.group?
      render json: { error: 'mate_conversations_cannot_be_muted' }, status: :unprocessable_entity
      return
    end

    membership = @conversation.memberships.find_by(account_id: current_account.id)
    unless membership
      render json: { error: 'not_a_member' }, status: :unprocessable_entity
      return
    end

    membership.update!(muted: value)
    render json: @conversation.reload, serializer: REST::Nudges::ConversationSerializer, scope: current_account
  end

  def set_conversation
    @conversation = Nudges::Conversation.find(params[:id])
  end

  # A conversation is only accessible to its participants — the two
  # Mate accounts or the Krew's members.
  def authorize_participant!
    return if @conversation.participant?(current_account, pending_ok: INVITE_ACTIONS.include?(action_name))

    render json: { error: 'not_found' }, status: 404
  end

  # Time-boxed conversations clear on expiry per brief §Surface 3.
  # The sidebar list already filters via the `.active` scope; this
  # closes the direct-URL gap by returning 410 on any read/write to
  # an expired row (participant or not).
  def reject_if_expired!
    return unless @conversation.expired?

    render json: { error: 'gone' }, status: 410
  end

  # Interleave messages + events chronologically. STREAM_LIMIT rows
  # per fetch. `before` is an optional Time cursor — only items with
  # `created_at < before` are considered, powering "Load older".
  def interleaved_stream(conversation, before: nil)
    messages = conversation.messages.reorder(id: :desc).limit(STREAM_LIMIT)
    events   = conversation.events.reorder(created_at: :desc).limit(STREAM_LIMIT)

    if before
      messages = messages.where(Nudges::ConversationMessage.arel_table[:created_at].lt(before))
      events   = events.where(Nudges::Event.arel_table[:created_at].lt(before))
    end

    items = messages.map { |m| serialize_message(m) } + events.map { |e| serialize_event(e) }
    items.sort_by { |item| item[:created_at] }.reverse.first(STREAM_LIMIT)
  end

  def parse_before(value)
    Time.iso8601(value.to_s)
  rescue ArgumentError
    nil
  end

  def serialize_message(message)
    {
      kind: 'message',
      **REST::Nudges::MessageSerializer.new(message, scope: current_account).as_json,
      created_at: message.created_at.iso8601,
    }
  end

  def serialize_event(event)
    {
      kind: 'event',
      **REST::Nudges::EventSerializer.new(event).as_json,
      created_at: event.created_at.iso8601,
    }
  end
end
