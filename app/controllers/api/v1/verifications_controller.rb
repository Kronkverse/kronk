# frozen_string_literal: true

# Verification (docs/spaces/profile.md, Verification), in two layers.
#
#   POST   /api/v1/verifications             — Verify a Mate on the Kronk
#                                              layer: "I know this is really
#                                              them" (account_id)
#   POST   /api/v1/verifications/bump        — a bump between two Anthemos
#                                              phones: each has verified the
#                                              other on the Anthemos layer
#   DELETE /api/v1/verifications/:account_id — withdraw yours of them, on one
#                                              layer (layer, default kronk)
#
# A bump: the phone that read the other (the reader) posts its own link, the
# other phone's link, the nonce and time both signed, and both signatures
# over InPersonBump.message_parts. Kronk checks each signature against the
# key it knows for that phone, the time against its clock, and that the
# nonce is new, so a bump can't be replayed, made up from a token alone, or
# made by one phone for two people.
class Api::V1::VerificationsController < Api::BaseController
  before_action -> { doorkeeper_authorize! :write, :'write:accounts' }
  before_action :require_user!

  def create
    target = Account.find(params.require(:account_id))
    return refuse('not_mates') unless target.id != current_account.id && current_account.mate?(target)
    return refuse('not_available') if target.unavailable? || target.blocking?(current_account)

    row = AccountVerification.verify!(current_account, target)
    render json: { account_id: target.id.to_s, layer: row.layer, verified_at: row.verified_at.iso8601 }, status: 201
  rescue ActionController::ParameterMissing => e
    render json: { error: e.message }, status: 400
  end

  def bump
    reader_link = AnthemosLink.find_by!(account: current_account, id: params.require(:link_id))
    card_link = AnthemosLink.find(params.require(:other_link_id))
    other = card_link.account
    return refuse('same_account') if other.id == current_account.id
    return refuse('not_available') if other.unavailable? || !other.local? || other.blocking?(current_account) || current_account.blocking?(other)

    bumped_at = Time.zone.at(params.require(:bumped_at).to_i)
    return refuse('stale') if (Time.current - bumped_at).abs > InPersonBump::WINDOW

    nonce = params.require(:nonce).to_s
    return refuse('bad_nonce') unless nonce.length.between?(16, 128)

    parts = InPersonBump.message_parts(reader_link, card_link, nonce, bumped_at)
    signature = params.require(:signature).to_s
    other_signature = params.require(:other_signature).to_s
    return refuse('bad_signature') unless reader_link.verify?(signature, *parts) && card_link.verify?(other_signature, *parts)

    ApplicationRecord.transaction do
      bump = InPersonBump.create!(reader_account: current_account, card_account: other, nonce: nonce, bumped_at: bumped_at,
                                  reader_public_key: reader_link.public_key, card_public_key: card_link.public_key,
                                  reader_signature: signature, card_signature: other_signature)
      AccountVerification.record_bump!(bump)
    end
    [reader_link, card_link].each { |link| link.touch(:last_used_at) }

    render json: { account_id: other.id.to_s, layer: 'anthemos', verified_at: bumped_at.iso8601 }, status: 201
  rescue ActionController::ParameterMissing => e
    render json: { error: e.message }, status: 400
  rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
    refuse('used_nonce')
  end

  def destroy
    layer = params[:layer].to_s.presence_in(AccountVerification::LAYERS) || 'kronk'
    AccountVerification.find_by!(verifier_account: current_account, verified_account_id: params[:id], layer: layer).withdraw!
    head 204
  end

  private

  def refuse(error)
    render json: { error: error }, status: 422
  end
end
