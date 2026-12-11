# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Kronk::DailyKoin do
  def member(koin: 10, seen: 1.day.ago)
    user = Fabricate(:user, current_sign_in_at: seen)
    TokenBalance.for(user.account).update!(balance: koin)
    user.account
  end

  def accrued(account)
    TokenAccrual.where(account_id: account.id).pick(:micro).to_i
  end

  let(:day) { Date.new(2026, 12, 12) }

  before { TokenBalance.update_all(balance: 0) } # rubocop:disable Rails/SkipsModelValidations

  it 'shares one Koin among members by how much each holds' do
    tal = member(koin: 30)
    mango = member(koin: 10)

    described_class.release!(on: day)

    expect(accrued(tal)).to eq(750_000)
    expect(accrued(mango)).to eq(250_000)
    expect(TokenRelease.sole).to have_attributes(released_on: day, pool_micro: 1_000_000, holders: 2)
  end

  it 'hands out every millionth of the pool, whatever the split' do
    members = Array.new(3) { member(koin: 10) }

    described_class.release!(on: day)

    expect(members.sum { |m| accrued(m) }).to eq(1_000_000)
    expect(members.map { |m| accrued(m) }.sort).to eq([333_333, 333_333, 333_334])
  end

  it 'releases a day once' do
    tal = member

    described_class.release!(on: day)
    described_class.release!(on: day)

    expect(Kronk::Tokens.balance_of(tal)).to eq(11)
    expect(TokenRelease.count).to eq(1)
  end

  it 'moves a share into the balance a whole Koin at a time, keeping the rest building' do
    tal = member(koin: 30)
    member(koin: 10)

    described_class.release!(on: day)
    expect(Kronk::Tokens.balance_of(tal)).to eq(30)

    described_class.release!(on: day + 1)

    # 0.75 + (31 / 41 of the next Koin is not yet due: holdings unchanged at 30/10)
    expect(Kronk::Tokens.balance_of(tal)).to eq(31)
    expect(accrued(tal)).to eq(500_000)
    expect(TokenTransaction.release.sole).to have_attributes(account_id: tal.id, amount: 1)
  end

  it 'counts Koin staked on open proposals as held' do
    tal = member(koin: 10)
    mango = member(koin: 10)
    proposal = Proposal.create!(title: 'Add a thing', body: 'Please.', created_by_account_id: mango.id)
    Kronk::Tokens.back!(tal, proposal, 10)

    described_class.release!(on: day)

    expect(accrued(tal)).to eq(500_000)
  end

  it 'leaves out members not seen for ninety days, and shares theirs among the rest' do
    tal = member(koin: 10)
    gone = member(koin: 10, seen: 91.days.ago)

    described_class.release!(on: day)

    expect(accrued(gone)).to eq(0)
    expect(Kronk::Tokens.balance_of(tal)).to eq(11)
  end

  it 'adds Koin given back since the last release to the pool, once' do
    tal = member(koin: 10)
    mango = member(koin: 10)
    described_class.release!(on: day)

    Kronk::Tokens.give_back!(mango, 4)
    described_class.release!(on: day + 1)

    # Pool of 5 Koin over holdings of 10 and 6.
    expect(TokenRelease.order(:released_on).last.pool_micro).to eq(5_000_000)
    expect(Kronk::Tokens.balance_of(tal)).to eq(13)

    described_class.release!(on: day + 2)
    expect(TokenRelease.order(:released_on).last.pool_micro).to eq(1_000_000)
  end

  it 'waits, keeping what was given back, when there is nobody to share among' do
    expect(described_class.release!(on: day)).to be_nil
    expect(TokenRelease.count).to eq(0)
  end

  it 'keeps every balance equal to the sum of its transactions' do
    # Not `member`: that sets a balance with no transaction behind it.
    tal = Fabricate(:user, current_sign_in_at: 1.day.ago).account
    Kronk::Tokens.give_back!(tal, 3)
    3.times { |i| described_class.release!(on: day + i) }

    expect(TokenBalance.for(tal).reload).to be_reconciles
  end
end
