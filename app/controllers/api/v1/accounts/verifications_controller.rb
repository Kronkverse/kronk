# frozen_string_literal: true

# A person's verification, for the tick on their profile
# (docs/spaces/profile.md, Verification).
#
#   GET /api/v1/accounts/:account_id/verifications
#
#   { tick: "anthemos" | "kronk" | null,
#     kronk:    { count: 2, verifiers: [<account>, …] },
#     anthemos: { count: 1, verifiers: [<account>, …] },
#     verified_by_you: { kronk: true, anthemos: false },
#     can_verify: false }
#
# One verification on a layer is enough for its tick; Anthemos replaces
# Kronk (Tal, 2026-12-11). Who verified them is open to every member, as
# every member's name and picture is, less suspended accounts and anyone
# the viewer has blocked or muted; the viewer's Mates come first.
# `can_verify`: the viewer is their Mate and hasn't verified them on Kronk.
class Api::V1::Accounts::VerificationsController < Api::BaseController
  LIMIT = 200

  before_action -> { doorkeeper_authorize! :read, :'read:accounts' }
  before_action :require_user!

  def index
    target = Account.find(params[:account_id])
    hidden = target.unavailable? || target.blocking?(current_account)
    layers = AccountVerification::LAYERS.index_with { |layer| hidden ? [] : verifiers(target, layer) }
    mine = hidden ? [] : AccountVerification.active.where(verifier_account: current_account, verified_account: target).pluck(:layer)

    render json: {
      tick: AccountVerification::LAYERS.reverse.find { |layer| layers[layer].any? },
      **layers.transform_values { |accounts| { count: accounts.size, verifiers: serialize(accounts.first(LIMIT)) } },
      verified_by_you: AccountVerification::LAYERS.index_with { |layer| mine.include?(layer) },
      can_verify: !hidden && !mine.include?('kronk') && target.id != current_account.id && current_account.mate?(target),
    }
  end

  private

  def verifiers(target, layer)
    rows = AccountVerification.active.where(verified_account: target, layer: layer).order(verified_at: :desc)
    order = rows.pluck(:verifier_account_id)
    accounts = Account.where(id: order).without_suspended.not_excluded_by_account(current_account).to_a
    mate_ids = current_account.mates.where(id: accounts.map(&:id)).pluck(:id).to_set
    accounts.sort_by { |a| [mate_ids.include?(a.id) ? 0 : 1, order.index(a.id)] }
  end

  def serialize(accounts)
    ActiveModelSerializers::SerializableResource.new(accounts, each_serializer: REST::AccountSerializer)
  end
end
