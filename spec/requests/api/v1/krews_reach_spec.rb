# frozen_string_literal: true

require 'rails_helper'

# An invite-only Krew isn't listed, so its page and its people are for its
# members, whoever holds its invite link, and whoever has a pending invite.
# Anyone else gets a 404, as if it weren't there.
RSpec.describe 'API V1 Krews reach' do
  let(:seeder) { Fabricate(:user).account }
  let(:viewer) { Fabricate(:user) }
  let(:token) { Fabricate(:accessible_access_token, resource_owner_id: viewer.id, scopes: 'read') }
  let(:headers) { { 'Authorization' => "Bearer #{token.token}" } }
  let(:krew) { make_krew('invite_only') }

  def make_krew(access)
    Krew.create!(slug: "hidden-#{access.tr('_', '-')}", name: 'Hidden', access: access, seeded_by: seeder,
                 invite_token: 'sekret', last_activity_at: Time.current).tap do |krew|
      krew.krew_memberships.create!(account: seeder, role: 'seeder', source: 'direct')
    end
  end

  def statuses_for(krew, **params)
    get "/api/v1/krews/#{krew.slug}", headers: headers, params: params
    page = response.status
    get "/api/v1/krews/#{krew.slug}/members", headers: headers, params: params
    [page, response.status]
  end

  it "isn't there for someone outside it" do
    expect(statuses_for(krew)).to eq [404, 404]
  end

  it 'opens for a member' do
    krew.krew_memberships.create!(account: viewer.account, role: 'member', source: 'direct')

    expect(statuses_for(krew)).to eq [200, 200]
  end

  it 'opens with its invite link, and not with a wrong one', :aggregate_failures do
    expect(statuses_for(krew, k: 'sekret')).to eq [200, 200]
    expect(statuses_for(krew, k: 'guess')).to eq [404, 404]
  end

  it 'opens for someone invited who has not answered yet' do
    Nudges::Conversation.invite_to_krew!(krew, viewer.account, seeder)

    expect(statuses_for(krew)).to eq [200, 200]
  end

  it 'stays open to everyone when the Krew is listed' do
    expect(statuses_for(make_krew('approval'))).to eq [200, 200]
  end
end
