# frozen_string_literal: true

require 'rails_helper'

# Kommons "Editable names of Komponents" (2026-12-11): anyone in the projekt
# edits any Komponent, and removes one while nothing in it is anyone else's
# (docs/spaces/freethedream.md).
RSpec.describe 'API V1 FreeTheDream Komponent editing' do
  let(:alice) { Fabricate(:user) }
  let(:bob)   { Fabricate(:user) }
  let(:cara)  { Fabricate(:user) }
  let!(:doof) do
    api(alice, :post, '/projects', project: { title: 'Mini Doof', krew_id: Fabricate(:krew, seeded_by: alice.account).id })
  end
  let!(:kitchen) { api(alice, :post, '/projects', project: { title: 'Kitchen', parent_id: doof['id'] }) }

  def headers_for(user)
    token = Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: 'read:statuses write:statuses')
    { 'Authorization' => "Bearer #{token.token}" }
  end

  def api(user, verb, path, params = {})
    public_send(verb, "/api/v1/freethedream#{path}", params: params, headers: headers_for(user), as: :json)
    response.parsed_body
  end

  before { api(bob, :post, "/projects/#{doof['id']}/join") }

  it "lets anyone in the projekt rename a Komponent they didn't make", :aggregate_failures do
    expect(api(bob, :get, "/projects/#{kitchen['id']}")['can']).to include('edit' => true, 'remove' => true)

    api(bob, :patch, "/projects/#{kitchen['id']}", project: { title: 'Food', description: 'All the cooking' })
    expect(response).to have_http_status(200)
    expect(Freethedream::Project.find(kitchen['id'])).to have_attributes(title: 'Food', description: 'All the cooking')
  end

  it 'keeps the projekt itself to its owner, and Komponents to people in it', :aggregate_failures do
    api(bob, :patch, "/projects/#{doof['id']}", project: { title: 'Mine now' })
    expect(response).to have_http_status(403)

    api(cara, :patch, "/projects/#{kitchen['id']}", project: { title: 'Mine now' })
    expect(response).to have_http_status(403)
  end

  it "lets them remove it only while nothing in it is anyone else's", :aggregate_failures do
    api(alice, :post, '/items', item: { project_id: kitchen['id'], kind: 'job', title: 'Book the hall' })
    expect(api(bob, :get, "/projects/#{kitchen['id']}")['can']).to include('remove' => false)
    api(bob, :delete, "/projects/#{kitchen['id']}")
    expect(response).to have_http_status(403)

    pantry = api(alice, :post, '/projects', project: { title: 'Pantry', parent_id: doof['id'] })
    api(bob, :post, '/items', item: { project_id: pantry['id'], kind: 'job', title: 'Shelves' })
    api(bob, :delete, "/projects/#{pantry['id']}")
    expect(response).to have_http_status(200)
    expect(Freethedream::Project.exists?(pantry['id'])).to be false
  end
end
