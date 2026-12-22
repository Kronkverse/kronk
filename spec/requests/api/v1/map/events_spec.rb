# frozen_string_literal: true

require 'rails_helper'

# GET /api/v1/map/events: the Map shows only your events: the ones you
# host and the ones you're going to or interested in (Kommons "Events on
# Map", 2026-10-27), and never one you may not see (Event#visible_to?).
# `?event=<slug>` adds that one event, if you may see it, for the event
# page's location link.
RSpec.describe 'Map event pins' do
  let(:author)   { Fabricate(:user) }
  let(:stranger) { Fabricate(:user) }
  # Its host's Place: an event is on the Map only through one (decisions.md,
  # 2026-12-22).
  let(:place) { MapPlace.create!(name: 'Fitzroy Gardens', latitude: -37.81, longitude: 144.96, account: author.account) }

  def headers_for(user)
    token = Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: 'read write')
    { 'Authorization' => "Bearer #{token.token}" }
  end

  def create_event(title, visibility, start: 2.days.from_now)
    post '/api/v1/events', headers: headers_for(author),
                           params: { title: title, start_time: start.iso8601, visibility: visibility }
    expect(response).to have_http_status(200)
    event = Event.find(response.parsed_body['id'])
    KornerAttachment.create!(source_slug: 'kalendar', source_id: event.id, target_slug: 'map', target_id: place.id,
                             kind: 'link', created_by_account: author.account)
    event
  end

  def pin_titles_for(user, params = {})
    get '/api/v1/map/events', headers: headers_for(user), params: params
    expect(response).to have_http_status(200)
    response.parsed_body.pluck(:title)
  end

  def answer(user, title, status)
    EventRsvp.create!(event: Event.find_by!(title: title), account: user.account, status: status)
  end

  before do
    create_event('Open picnic', 'public')
    create_event('Just me', 'mates')
  end

  it 'shows the host every event they host' do
    expect(pin_titles_for(author)).to contain_exactly('Open picnic', 'Just me')
  end

  it 'keeps an event on the map while it is on, and drops it once it is over', :aggregate_failures do
    Event.find_by!(title: 'Open picnic').update_columns(start_time: 1.hour.ago, end_time: 1.hour.from_now)
    Event.find_by!(title: 'Just me').update_columns(start_time: 5.hours.ago, end_time: nil)

    expect(pin_titles_for(author)).to contain_exactly('Open picnic')
  end

  it "doesn't show an event you only may see" do
    expect(pin_titles_for(stranger)).to be_empty
  end

  it "shows an event you're going to" do
    answer(stranger, 'Open picnic', :going)

    expect(pin_titles_for(stranger)).to contain_exactly('Open picnic')
  end

  it "shows an event you're interested in" do
    answer(stranger, 'Open picnic', :interested)

    expect(pin_titles_for(stranger)).to contain_exactly('Open picnic')
  end

  it "doesn't show an event you're not going to" do
    answer(stranger, 'Open picnic', :not_going)

    expect(pin_titles_for(stranger)).to be_empty
  end

  it "doesn't show an event you answered but may no longer see" do
    answer(stranger, 'Just me', :going)

    expect(pin_titles_for(stranger)).to be_empty
  end

  it 'adds the event the Map was opened for, when you may see it' do
    picnic = Event.find_by!(title: 'Open picnic')

    expect(pin_titles_for(stranger, event: picnic.slug)).to contain_exactly('Open picnic')
  end

  it "doesn't add the event the Map was opened for when you may not see it" do
    hidden = Event.find_by!(title: 'Just me')

    expect(pin_titles_for(stranger, event: hidden.slug)).to be_empty
    expect(pin_titles_for(stranger, event: 'no-such-event')).to be_empty
  end

  it "doesn't let hidden events use up the pin limit" do
    stub_const('Api::V1::Map::EventsController::MAX_PINS', 1)
    create_event('Earlier, just me', 'mates', start: 1.hour.from_now)
    answer(stranger, 'Earlier, just me', :going)
    answer(stranger, 'Open picnic', :going)

    expect(pin_titles_for(stranger)).to eq(['Open picnic'])
  end

  it 'counts who is going on each pin' do
    answer(stranger, 'Open picnic', :going)

    get '/api/v1/map/events', headers: headers_for(author)
    counts = response.parsed_body.to_h { |pin| [pin['title'], pin['going_count']] }
    expect(counts).to eq('Open picnic' => 1, 'Just me' => 0)
  end

  # A location is a Konnected Place: an old-style link can be cleared, never
  # set (decisions.md, 2026-12-22).
  describe 'an own location link' do
    let(:old) { 'https://www.openstreetmap.org/?mlat=-37.81&mlon=144.96' }

    it "isn't taken on a new event" do
      post '/api/v1/events', headers: headers_for(author),
                             params: { title: 'Old style', start_time: 2.days.from_now.iso8601, location_url: old, visibility: 'public' }

      expect(Event.find(response.parsed_body['id']).location_url).to be_blank
    end

    it 'is cleared, but not set, on an edit', :aggregate_failures do
      event = Event.find_by!(title: 'Open picnic')
      event.update_columns(location_url: old)

      patch "/api/v1/events/#{event.id}", headers: headers_for(author), params: { location_url: '' }
      expect(event.reload.location_url).to be_blank

      patch "/api/v1/events/#{event.id}", headers: headers_for(author), params: { location_url: old }
      expect(event.reload.location_url).to be_blank
    end
  end
end
