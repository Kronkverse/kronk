# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Kronk::BuilderRewards do
  let(:proposer) { Fabricate(:account) }
  let(:builder)  { Fabricate(:user) }
  let(:proposal) { Proposal.create!(title: 'Add a thing', body: 'It would help.', created_by_account_id: proposer.id) }

  def ship!(number: 7, partial: false, shipped_at: Time.utc(2026, 12, 20), uid: '4242')
    ProposalPullRequest.create!(proposal: proposal, number: number, title: "PR #{number}", author_uid: uid,
                                partial: partial, stage: :shipped, release: '2.1.19', shipped_at: shipped_at)
  end

  def connect!(user = builder, uid: '4242')
    Identity.create!(user: user, provider: 'github', uid: uid)
  end

  before { Kronk::ProposalStates.action!(proposal) }

  it 'pays the connected builder once their pull request has reached main' do
    connect!
    ship!

    expect { described_class.pay_owed! }.to change { Kronk::Tokens.balance_of(builder.account) }.by(1)
    expect(TokenTransaction.builder_payout.sole).to have_attributes(account_id: builder.account.id, proposal_id: proposal.id, amount: 1)
  end

  it 'pays a tenth of the backing, like the author' do
    backer = Fabricate(:account)
    Kronk::Tokens.grant!(backer, 20)
    waiting = Proposal.create!(title: 'Backed', body: 'Much wanted.', created_by_account_id: proposer.id)
    Kronk::Tokens.back!(backer, waiting, 30)
    Kronk::ProposalStates.action!(waiting)
    ProposalPullRequest.create!(proposal: waiting, number: 8, author_uid: '4242', stage: :shipped, shipped_at: Time.utc(2026, 12, 20))
    connect!

    expect { described_class.pay_owed! }.to change { Kronk::Tokens.balance_of(builder.account) }.by(3)
  end

  it 'pays once, however many times it runs' do
    connect!
    ship!

    described_class.pay_owed!

    expect { described_class.pay_owed! }.to_not(change { Kronk::Tokens.balance_of(builder.account) })
  end

  it 'pays one reward per proposal, to whoever opened the earliest pull request that finished it' do
    later = Fabricate(:user)
    connect!
    connect!(later, uid: '9999')
    ship!(number: 9, uid: '9999')
    ship!(number: 7)
    ship!(number: 5, partial: true, uid: '9999')

    described_class.pay_owed!

    expect(TokenTransaction.builder_payout.pluck(:account_id)).to eq([builder.account.id])
  end

  it 'waits for a builder who has not connected GitHub, and pays when they do' do
    ship!

    expect { described_class.pay_owed! }.to_not change(TokenTransaction.builder_payout, :count)

    connect!

    expect { described_class.pay_owed! }.to change { Kronk::Tokens.balance_of(builder.account) }.by(1)
  end

  it 'pays the same person for proposing and for building' do
    own = Proposal.create!(title: 'Mine', body: 'I will build it.', created_by_account_id: builder.account.id)
    Kronk::ProposalStates.action!(own)
    ProposalPullRequest.create!(proposal: own, number: 8, author_uid: '4242', stage: :shipped, shipped_at: Time.utc(2026, 12, 20))
    connect!

    described_class.pay_owed!
    Kronk::ProposalStates.close!(own, by: builder.account)

    expect(TokenTransaction.where(proposal_id: own.id, account_id: builder.account.id).pluck(:kind)).to contain_exactly('builder_payout', 'payout')
  end

  it 'pays nothing for work that has not reached main, shipped before rewards existed, or was annulled' do
    connect!
    ProposalPullRequest.create!(proposal: proposal, number: 7, author_uid: '4242', stage: :ready)
    old = Proposal.create!(title: 'Old', body: 'Long ago.', created_by_account_id: proposer.id)
    Kronk::ProposalStates.action!(old)
    ProposalPullRequest.create!(proposal: old, number: 3, author_uid: '4242', stage: :shipped, shipped_at: Time.utc(2026, 12, 8))
    gone = Proposal.create!(title: 'Gone', body: 'Withdrawn.', created_by_account_id: proposer.id)
    ProposalPullRequest.create!(proposal: gone, number: 4, author_uid: '4242', stage: :shipped, shipped_at: Time.utc(2026, 12, 20))
    Kronk::ProposalStates.annul!(gone)

    expect { described_class.pay_owed! }.to_not change(TokenTransaction.builder_payout, :count)
  end
end
