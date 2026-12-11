# frozen_string_literal: true

module Kronk
  # Pays the people who build proposals (docs/spaces/kommons.md, Koin and
  # backing). A builder is whoever opened the pull request that finished a
  # proposal, known to Kronk through a connected GitHub account.
  #
  # What counts is what reached main: a reward is owed once the finishing
  # pull request has shipped in a release and the proposal is actioned or
  # closed (so its backing is final). It is paid on the next run after both
  # are true and the builder's GitHub is connected, however much later that
  # is. Run after every pull-request sync.
  module BuilderRewards
    module_function

    # Builder rewards were decided on this day; work that shipped before it
    # was built without them and is not paid.
    SINCE = Time.utc(2026, 12, 11)

    def pay_owed!
      owed.sum do |pull_request|
        account = builder_of(pull_request)
        next 0 unless account

        proposal = pull_request.proposal
        proposal.with_lock { Kronk::Tokens.pay_builder!(proposal, account) }
      end
    end

    # One reward per proposal: the earliest pull request that finished it.
    # `Part of proposal:` PRs don't finish it and carry no reward.
    def owed
      ProposalPullRequest
        .stage_shipped.where(partial: false).where(shipped_at: SINCE..)
        .joins(:proposal).where(proposals: { status: [:actioned, :closed] })
        .where.not(proposal_id: TokenTransaction.builder_payout.select(:proposal_id))
        .includes(:proposal).order(:number).uniq(&:proposal_id)
    end

    def builder_of(pull_request)
      return if pull_request.author_uid.blank?

      Identity.find_by(provider: 'github', uid: pull_request.author_uid)&.user&.account
    end
  end
end
