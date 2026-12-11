# frozen_string_literal: true

# Hourly: settle what has shipped (docs/spaces/kommons.md, Lifecycle).
#
# - Every actioned proposal's stakes are back with its backers. action! does
#   that itself; this catches the ones actioned before it did, and any that
#   failed part-way. refund_all! pays only what is still owed.
# - An actioned proposal its proposer has not closed closes itself after
#   ProposalStates::AUTO_CLOSE_AFTER.
#
# One bad row never stops the rest.
class Scheduler::KommonsSettleScheduler
  include Sidekiq::Worker

  sidekiq_options retry: 0

  def perform
    Proposal.actioned.find_each do |proposal|
      proposal.with_lock { Kronk::Tokens.refund_all!(proposal) }
      Kronk::ProposalStates.close!(proposal, by: nil) if overdue?(proposal)
    rescue => e
      Rails.logger.error("Kommons settle: proposal #{proposal.id}: #{e.class} #{e.message}")
    end
  end

  private

  def overdue?(proposal)
    proposal.actioned_at.present? && proposal.actioned_at <= Kronk::ProposalStates::AUTO_CLOSE_AFTER.ago
  end
end
