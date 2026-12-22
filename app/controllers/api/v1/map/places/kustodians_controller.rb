# frozen_string_literal: true

# Kustodians: who looks after a Place (decisions.md, 2026-12-22, for Sites;
# docs/spaces/map.md, Kustodians).
#
#   GET    /api/v1/map/places/:place_id/kustodians
#   POST   /api/v1/map/places/:place_id/kustodians           { account_id }
#   POST   /api/v1/map/places/:place_id/kustodians/accept
#   DELETE /api/v1/map/places/:place_id/kustodians/:account_id
#
# A Kustodian invites a Mate, or someone who can already see the Place; the
# invite is a Nudge, and they look after it once they accept. Anyone steps
# down or turns an invite down themselves; a Kustodian takes back an invite
# that hasn't been taken up. The last Kustodian can't step down: they invite
# someone to hand over to first. Nobody takes another Kustodian off.
class Api::V1::Map::Places::KustodiansController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:accounts' }, only: :index
  before_action -> { doorkeeper_authorize! :write, :'write:accounts' }, except: :index
  before_action :require_user!
  before_action :set_place
  before_action :require_kustodian!, only: :create

  def index
    # Everyone who can see it sees its Kustodians; invites that are still
    # open show to Kustodians, and to whoever is invited.
    rows = @place.kustodianships.includes(:account, :invited_by_account).order(:accepted_at, :created_at)
    rows = rows.accepted.or(rows.where(account_id: current_account.id)) unless @place.kustodian?(current_account)
    render json: rows.map { |row| serialize(row) }
  end

  def create
    account = Account.find_by(id: params[:account_id])
    return render json: { error: 'Account not found' }, status: 404 if account.nil? || account.unavailable?
    return render json: { error: 'Already asked' }, status: 422 if @place.kustodianships.exists?(account_id: account.id)
    return render json: { error: 'You can invite a Mate, or someone who can see this place' }, status: 403 unless invitable?(account)

    row = @place.kustodianships.create!(account: account, invited_by_account: current_account)
    Kronk::KornerEvents.publish('map.place.kustodian_invited',
                                actor_account_id: current_account.id, recipient_account_id: account.id, place_id: @place.id)
    render json: serialize(row)
  end

  def accept
    row = @place.kustodianships.invited.find_by(account_id: current_account.id)
    return render json: { error: 'No invite to accept' }, status: 404 if row.nil?

    row.update!(accepted_at: Time.now.utc)
    render json: serialize(row)
  end

  def destroy
    row = @place.kustodianships.find_by(account_id: params[:id])
    return render json: { error: 'Not a Kustodian' }, status: 404 if row.nil?

    yours = row.account_id == current_account.id
    return render json: { error: 'Only they can step down' }, status: 403 unless yours || (!row.accepted? && @place.kustodian?(current_account))
    return render json: { error: 'Invite someone to look after it before you step down' }, status: 422 if yours && row.accepted? && last_kustodian?

    row.destroy!
    render_empty
  end

  private

  def set_place
    @place = MapPlace.find_by(id: params[:place_id])
    invited = @place&.kustodianships&.invited&.exists?(account_id: current_account.id)
    render json: { error: 'Place not found' }, status: 404 unless @place && (invited || @place.visible_to?(current_account))
  end

  def require_kustodian!
    render json: { error: 'Only a Kustodian can invite' }, status: 403 unless @place.kustodian?(current_account)
  end

  def invitable?(account)
    current_account.mate?(account) || @place.visible_to?(account)
  end

  def last_kustodian?
    @place.kustodianships.accepted.count <= 1
  end

  def serialize(row)
    {
      account: REST::AccountSerializer.new(row.account).as_json.slice(:id, :username, :acct, :display_name, :avatar),
      accepted: row.accepted?,
      invited_by: row.invited_by_account&.acct,
    }
  end
end
