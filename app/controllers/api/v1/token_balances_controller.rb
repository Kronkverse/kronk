# frozen_string_literal: true

# The signed-in account's Kommons token (₭oin) wallet — read-only, for the
# balance card on the Kommons surface. All arithmetic lives in Kronk::Tokens;
# this only reports the current picture:
#
#   available    — spendable balance right now
#   staked       — tokens currently behind open or claimed proposals
#   staked_seeds — how many proposals those tokens are spread across
#   accruing     — the fraction of a Koin building up from daily-Koin shares
#   total        — available + staked (what returns to you as those ship)
#
# Backings are never deleted (a refund is a TokenTransaction), so "staked" is
# derived from backings whose proposal still holds its stakes: open or
# claimed. Stakes go back when a proposal is actioned or annulled.
class Api::V1::TokenBalancesController < Api::BaseController
  before_action -> { doorkeeper_authorize! :write }, only: [:give_back]
  before_action :require_user!

  HOLDING_STATUSES = Proposal.statuses.values_at(*Proposal::ACTIVE_STATES).freeze

  def show
    available = Kronk::Tokens.balance_of(current_account)

    live = ProposalBacking
           .for_account(current_account.id)
           .joins(:proposal)
           .where(proposals: { status: HOLDING_STATUSES })

    staked = live.sum(:amount)
    staked_seeds = live.distinct.count(:proposal_id)

    render json: {
      available: available,
      staked: staked,
      staked_seeds: staked_seeds,
      accruing: Kronk::DailyKoin.accruing(current_account),
      total: available + staked,
    }
  end

  # POST /api/v1/token_balance/give_back — return Koin to Kronk, to be shared
  # among everyone in the next daily release. It can't be taken back.
  def give_back
    Kronk::Tokens.give_back!(current_account, params[:amount])
    show
  rescue Kronk::Tokens::InvalidAmount, Kronk::Tokens::InsufficientBalance
    render json: { error: 'Enter an amount of Koin you have available.' }, status: :unprocessable_entity # rubocop:disable I18n/RailsI18n/DecorateString
  end
end
