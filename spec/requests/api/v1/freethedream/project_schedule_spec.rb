# frozen_string_literal: true

require 'rails_helper'

# A projekt's own schedule (Tal, 2026-12-13: "should be able to create a
# schedule without needing to create/konnect an event first"): lines on the
# projekt itself, no event made, kept by anyone in it
# (docs/spaces/freethedream.md and kalendar.md, Schedule).
RSpec.describe 'API V1 FreeTheDream projekt schedule' do
  let(:alice) { Fabricate(:user) }
  let(:bob)   { Fabricate(:user) }
  let(:cara)  { Fabricate(:user) }
  let!(:doof) { Freethedream::Project.create!(title: 'Mini Doof', owner: alice.account, spaces: %w(kalendar schedule)) }
  let(:day)   { 3.days.from_now.to_date }

  before { doof.add_member!(bob.account) }

  def api(user, verb, path, params = {})
    token = Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: 'read:statuses write:statuses')
    headers = { 'Authorization' => "Bearer #{token.token}" }
    public_send(verb, "/api/v1/freethedream/projects/#{doof.id}/schedule#{path}", params: params, headers: headers, as: :json)
    response.parsed_body
  end

  it 'takes lines from anyone in the projekt, with no event', :aggregate_failures do
    expect { api(bob, :post, '/lines', day: day.iso8601, start: '16:00', title: 'Bob arrives') }
      .to_not change(Event, :count)
    expect(response).to have_http_status(200)

    body = api(alice, :post, '/lines', day: (day + 1).iso8601, start: '10:00', end: '12:00', title: 'Build the stage', note: 'Bring gloves')
    expect(body['can_edit']).to be true
    expect(body['lines'].map { |line| line.slice('day', 'start', 'end', 'title') }).to eq [
      { 'day' => day.iso8601, 'start' => '16:00', 'end' => nil, 'title' => 'Bob arrives' },
      { 'day' => (day + 1).iso8601, 'start' => '10:00', 'end' => '12:00', 'title' => 'Build the stage' },
    ]
    expect(doof.schedule_lines.pluck(:event_id)).to eq [nil, nil]
  end

  it 'changes and removes a line', :aggregate_failures do
    line = doof.schedule_lines.create!(day: day, start_minute: 600, title: 'Doors')

    expect(api(bob, :patch, "/lines/#{line.id}", title: 'Doors open', end: '11:00')['lines'].first)
      .to include('title' => 'Doors open', 'end' => '11:00')
    expect(api(bob, :delete, "/lines/#{line.id}")['lines']).to eq []
  end

  it 'is read by whoever sees the projekt, kept only by those in it', :aggregate_failures do
    doof.schedule_lines.create!(day: day, start_minute: 600, title: 'Doors')

    body = api(cara, :get, '')
    expect(response).to have_http_status(200)
    expect(body).to include('can_edit' => false)
    expect(body['lines'].pluck('title')).to eq ['Doors']

    api(cara, :post, '/lines', day: day.iso8601, start: '10:00', title: 'Gatecrash')
    expect(response).to have_http_status(403)
    expect(doof.schedule_lines.count).to eq 1
  end

  it "keeps the projekt's lines when it later gets an event", :aggregate_failures do
    doof.schedule_lines.create!(day: day, start_minute: 600, title: 'Doors')
    event = Event.create!(account: alice.account, title: 'Mini Doof', start_time: 3.days.from_now, end_time: 4.days.from_now)
    KornerAttachment.create!(source_slug: 'kalendar', source_id: event.id, target_slug: 'freethedream', target_id: doof.id,
                             kind: 'link', created_by_account: alice.account)

    expect(api(bob, :get, '')['lines'].pluck('title')).to eq ['Doors']
    expect(event.schedule_lines).to be_empty
  end

  it "is a projekt's, not a Komponent's" do
    gang = Freethedream::Project.create!(title: 'Kitchen', owner: alice.account, parent: doof)
    token = Fabricate(:accessible_access_token, resource_owner_id: alice.id, scopes: 'read:statuses')
    get "/api/v1/freethedream/projects/#{gang.id}/schedule", headers: { 'Authorization' => "Bearer #{token.token}" }

    expect(response).to have_http_status(404)
  end

  it 'holds a line to one owner, an event or a projekt', :aggregate_failures do
    event = Event.create!(account: alice.account, title: 'Mini Doof', start_time: 3.days.from_now)

    expect(EventScheduleLine.new(day: day, start_minute: 600, title: 'Doors')).to_not be_valid
    expect(EventScheduleLine.new(event: event, freethedream_project: doof, day: day, start_minute: 600, title: 'Doors')).to_not be_valid
    expect(EventScheduleLine.new(freethedream_project: doof, day: day, start_minute: 600, title: 'Doors')).to be_valid
  end
end
