# frozen_string_literal: true

require 'rails_helper'

# Kommons "Schedule" (Tal, 2026-12-11): a projekt's Schedule is a Kalendar
# tool turned on from Konnect, not a section every projekt has
# (docs/spaces/freethedream.md, Schedule).
RSpec.describe 'API V1 FreeTheDream Schedule space' do
  let(:alice) { Fabricate(:user) }
  let(:doof) { Freethedream::Project.create!(title: 'Mini Doof', owner: alice.account) }

  def api(verb, path, params = {})
    token = Fabricate(:accessible_access_token, resource_owner_id: alice.id, scopes: 'read:statuses write:statuses')
    public_send(verb, "/api/v1/freethedream#{path}", params: params, headers: { 'Authorization' => "Bearer #{token.token}" }, as: :json)
    response.parsed_body
  end

  it 'turns Schedule on from Konnect, with Events', :aggregate_failures do
    expect(api(:get, "/projects/#{doof.id}")['spaces']).to_not include('schedule')

    body = api(:post, "/projects/#{doof.id}/spaces", korner: 'schedule')
    expect(response).to have_http_status(200)
    expect(body['spaces']).to include('kalendar', 'schedule')
  end

  it 'keeps the section for a projekt whose event already has a schedule' do
    event = Event.create!(account: alice.account, title: 'Mini Doof', start_time: 3.days.from_now, end_time: 4.days.from_now)
    KornerAttachment.create!(source_slug: 'kalendar', source_id: event.id, target_slug: 'freethedream', target_id: doof.id,
                             kind: 'link', created_by_account: alice.account)
    EventScheduleLine.create!(event: event, day: 3.days.from_now.to_date, start_minute: 600, title: 'Doors')

    expect(api(:get, "/projects/#{doof.id}")['spaces']).to include('schedule')
  end
end
