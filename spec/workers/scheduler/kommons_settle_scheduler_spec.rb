# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Scheduler::KommonsSettleScheduler do
  let(:proposer) { Fabricate(:account) }
  let(:backer)   { Fabricate(:account) }
  let(:proposal) { Proposal.create!(title: 'Add a thing', body: 'It would help.', created_by_account_id: proposer.id) }

  it 'closes an actioned proposal fourteen days on, paying its author' do
    Kronk::ProposalStates.action!(proposal)
    proposal.update!(actioned_at: 15.days.ago)

    expect { described_class.new.perform }.to change { Kronk::Tokens.balance_of(proposer) }.by(1)
    expect(proposal.reload).to be_closed
  end

  it 'leaves one actioned more recently for its proposer to close' do
    Kronk::ProposalStates.action!(proposal)
    proposal.update!(actioned_at: 13.days.ago)

    described_class.new.perform

    expect(proposal.reload).to be_actioned
  end

  it 'returns stakes still held on a proposal actioned before stakes went back at that point' do
    Kronk::Tokens.back!(backer, proposal, 4)
    proposal.update!(status: :actioned, actioned_at: Time.now.utc)

    expect { described_class.new.perform }.to change { Kronk::Tokens.balance_of(backer) }.by(4)
    expect { described_class.new.perform }.to_not(change { Kronk::Tokens.balance_of(backer) })
  end

  it 'carries on past a proposal that fails' do
    broken = Proposal.create!(title: 'Broken', body: 'Oops.', created_by_account_id: proposer.id, status: :actioned, actioned_at: 15.days.ago)
    Kronk::ProposalStates.action!(proposal)
    proposal.update!(actioned_at: 15.days.ago)
    allow(Kronk::Tokens).to receive(:refund_all!).and_call_original
    allow(Kronk::Tokens).to receive(:refund_all!).with(broken).and_raise(StandardError, 'no')

    described_class.new.perform

    expect(proposal.reload).to be_closed
  end
end
