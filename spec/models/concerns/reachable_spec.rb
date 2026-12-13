# frozen_string_literal: true

require 'rails_helper'

# Me is quiet, not hidden (decisions.md, 2026-12-13), for korner records
# with a reach of their own. A Film stands in for them all.
RSpec.describe Reachable do
  let(:owner)    { Fabricate(:account) }
  let(:stranger) { Fabricate(:account) }

  def film(visibility: :self_only)
    Film.create!(owner: owner, title: 'Harvest film', visibility: visibility)
  end

  def seen_by?(record, viewer)
    [record.visible_to?(viewer), Film.visible_to(viewer).exists?(id: record.id)]
  end

  it 'shows a Me record to whoever can see its owner’s profile' do
    record = film

    expect(record.quiet).to be true
    expect(seen_by?(record, stranger)).to eq [true, true]
    expect(seen_by?(record, nil)).to eq [false, false]

    owner.update!(profile_visibility: :mates)
    expect(seen_by?(record.reload, stranger)).to eq [false, false]
  end

  it 'keeps an older Me record its owner’s alone' do
    record = film
    record.update_columns(quiet: false)

    expect(seen_by?(record.reload, stranger)).to eq [false, false]
  end

  it 'keeps out anyone kept out' do
    record = film
    record.sync_audience_people!(added: [], removed: [stranger.id])

    expect(seen_by?(record.reload, stranger)).to eq [false, false]
  end

  it 'leaves a Me with Krews or people added to them alone' do
    krew = Krew.create!(slug: 'walkers', name: 'Walkers', access: 'open')
    krew.krew_memberships.create!(account: owner)
    with_krew = film
    with_krew.sync_audience_krews!([krew.id])
    friend = Fabricate(:account)
    with_person = film
    with_person.sync_audience_people!(added: [friend.id], removed: [])

    expect(seen_by?(with_krew.reload, stranger)).to eq [false, false]
    expect(seen_by?(with_person.reload, stranger)).to eq [false, false]
    expect(seen_by?(with_person, friend)).to eq [true, true]
  end

  it 'is quiet when Me is chosen later, and not when another Me is held by Same as' do
    record = film(visibility: :mates)
    status = PostStatusService.new.call(owner, text: 'Harvest film', visibility: 'mates')
    record.update_columns(status_id: status.id)

    record.update!(visibility: :self_only)
    expect(record.quiet).to be true
    expect(status.reload.profile_account_id).to eq owner.id

    record.update!(visibility: :public)
    expect(record.quiet).to be false
    expect(status.reload.profile_account_id).to be_nil

    Kronk::Audience.write(record, tier: 'self_only', krew_ids: [])
    expect(record.reload.quiet).to be false
  end
end
