# frozen_string_literal: true

require 'rails_helper'

# Kommons "Editable names of Komponents" (Tal, 2026-12-10): a Komponent
# merges into another, which takes its checklist and the rest
# (docs/spaces/freethedream.md).
RSpec.describe 'API V1 FreeTheDream Komponent merging' do
  let(:alice) { Fabricate(:user) }
  let(:bob)   { Fabricate(:user) }
  let(:cara)  { Fabricate(:user) }
  let!(:doof) do
    api(alice, :post, '/projects', project: { title: 'Mini Doof', krew_id: Fabricate(:krew, seeded_by: alice.account).id })
  end
  let!(:kitchen) { api(alice, :post, '/projects', project: { title: 'Kitchen', parent_id: doof['id'] }) }
  let!(:food)    { api(alice, :post, '/projects', project: { title: 'Food', parent_id: doof['id'] }) }

  def headers_for(user)
    token = Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: 'read:statuses write:statuses')
    { 'Authorization' => "Bearer #{token.token}" }
  end

  def api(user, verb, path, params = {})
    public_send(verb, "/api/v1/freethedream#{path}", params: params, headers: headers_for(user), as: :json)
    response.parsed_body
  end

  before { api(bob, :post, "/projects/#{doof['id']}/join") }

  it 'carries its checklist, elements and people across, and its address', :aggregate_failures do
    job = api(alice, :post, '/items', item: { project_id: kitchen['id'], kind: 'job', title: 'Book the hall' })
    stove = api(alice, :post, '/projects', project: { title: 'Stove', parent_id: kitchen['id'] })
    api(bob, :post, "/projects/#{kitchen['id']}/join_gang")

    merged = api(bob, :post, "/projects/#{kitchen['id']}/merge", into: food['id'])
    expect(response).to have_http_status(200)
    expect(merged['id']).to eq food['id']

    expect(Freethedream::Project.exists?(kitchen['id'])).to be false
    expect(Freethedream::Placement.where(project_id: food['id']).pluck(:item_id)).to include(job['id'].to_i)
    expect(Freethedream::Project.find(stove['id']).parent_id).to eq food['id'].to_i
    expect(Freethedream::GangMember.exists?(project_id: food['id'], account_id: bob.account.id)).to be true
    expect(Freethedream::Project.by_link!(kitchen['slug']).id).to eq food['id'].to_i
    expect(Freethedream::Project.find(food['id']).title).to eq 'Food'
  end

  it "is for people in the projekt, between two of the projekt's Komponents", :aggregate_failures do
    api(cara, :post, "/projects/#{kitchen['id']}/merge", into: food['id'])
    expect(response).to have_http_status(403)

    api(bob, :post, "/projects/#{kitchen['id']}/merge", into: doof['id'])
    expect(response).to have_http_status(403)

    elsewhere = api(alice, :post, '/projects', project: { title: 'Fair', krew_id: Fabricate(:krew, seeded_by: alice.account).id })
    stall = api(alice, :post, '/projects', project: { title: 'Stall', parent_id: elsewhere['id'] })
    api(alice, :post, "/projects/#{kitchen['id']}/merge", into: stall['id'])
    expect(response).to have_http_status(403)
    expect(Freethedream::Project.exists?(kitchen['id'])).to be true
  end
end
