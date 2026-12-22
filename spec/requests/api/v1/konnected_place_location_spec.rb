# frozen_string_literal: true

require 'rails_helper'

# decisions.md, 2026-10-23, "Location fields become Konnect → Map": a
# record's location is the Place it is Konnected to. Whatever reads a
# location falls back to that Place when the record's own old fields are
# empty; own fields still win (older records, the Android app).
RSpec.describe 'Location from a Konnected Place' do
  let(:author)   { Fabricate(:user) }
  let(:stranger) { Fabricate(:user) }
  let(:place) do
    MapPlace.create!(account: author.account, name: 'Fitzroy Gardens', address: 'Wellington Pde, East Melbourne',
                     latitude: -37.8136, longitude: 144.9799)
  end

  def headers_for(user)
    token = Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: 'read write')
    { 'Authorization' => "Bearer #{token.token}" }
  end

  def link(slug, id, to: place, by: author)
    KornerAttachment.create!(source_slug: slug, source_id: id, target_slug: 'map', target_id: to.id,
                             kind: 'link', created_by_account: by.account)
  end

  # An own `location_url` is what an event made before 2026-12-22 may have;
  # the API no longer takes one, so it's set on the row.
  def create_event(title, visibility: 'public', location_url: nil, **params)
    post '/api/v1/events', headers: headers_for(author),
                           params: { title: title, start_time: 2.days.from_now.iso8601, visibility: visibility, **params }
    expect(response).to have_http_status(200)
    Event.find(response.parsed_body['id']).tap { |event| event.update_columns(location_url: location_url) if location_url }
  end

  def pins_for_events(user)
    get '/api/v1/map/events', headers: headers_for(user)
    response.parsed_body.index_by { |pin| pin['title'] }
  end

  describe 'events' do
    it "reads the Place's name and point when the event has no location" do
      event = create_event('Picnic')
      link('kalendar', event.id)

      get "/api/v1/events/#{event.id}", headers: headers_for(author)

      expect(response.parsed_body['location_name']).to eq('Fitzroy Gardens')
      url = response.parsed_body['location_url']
      expect(Kronk::OsmPin.parse(url)).to include(lat: be_within(0.0001).of(-37.8136), lng: be_within(0.0001).of(144.9799))
    end

    it 'reads it the other way round too, a Place linked to the event by its host' do
      event = create_event('Picnic')
      KornerAttachment.create!(source_slug: 'map', source_id: place.id, target_slug: 'kalendar', target_id: event.id,
                               kind: 'link', created_by_account: author.account)

      get "/api/v1/events/#{event.id}", headers: headers_for(author)

      expect(response.parsed_body['location_name']).to eq('Fitzroy Gardens')
    end

    it "keeps the event's own location" do
      event = create_event('Picnic', location_name: 'The rotunda', location_url: 'https://www.openstreetmap.org/?mlat=-33.87&mlon=151.21')
      link('kalendar', event.id)

      get "/api/v1/events/#{event.id}", headers: headers_for(author)

      expect(response.parsed_body).to include('location_name' => 'The rotunda',
                                              'location_url' => 'https://www.openstreetmap.org/?mlat=-33.87&mlon=151.21')
      # Its page shows the Place alone (decisions.md, 2026-10-27), and its
      # edit form the own address, to remove.
      expect(response.parsed_body).to include('place_id' => place.id.to_s,
                                              'own_location' => { 'name' => 'The rotunda', 'url' => 'https://www.openstreetmap.org/?mlat=-33.87&mlon=151.21' })
    end

    it 'has no own location when it reads its Place' do
      event = create_event('Picnic')
      link('kalendar', event.id)

      get "/api/v1/events/#{event.id}", headers: headers_for(author)

      expect(response.parsed_body).to include('place_id' => place.id.to_s, 'own_location' => nil)
    end

    it "doesn't let someone else's Place say where the event is" do
      event = create_event('Picnic')
      theirs = MapPlace.create!(account: stranger.account, name: 'Somewhere else', latitude: 1, longitude: 1)
      KornerAttachment.create!(source_slug: 'map', source_id: theirs.id, target_slug: 'kalendar', target_id: event.id,
                               kind: 'link', created_by_account: stranger.account)

      get "/api/v1/events/#{event.id}", headers: headers_for(author)

      expect(response.parsed_body['location_name']).to be_nil
    end

    # decisions.md, 2026-10-27: the Place is read live, so someone else's
    # would let its maker move the event, and hand the event's audience an
    # address they can't otherwise see.
    it "doesn't take its location from someone else's Place, even when its host Konnected it" do
      event = create_event('Picnic')
      theirs = MapPlace.create!(account: stranger.account, name: 'Somewhere else', latitude: 1, longitude: 1)
      link('kalendar', event.id, to: theirs)

      get "/api/v1/events/#{event.id}", headers: headers_for(author)
      expect(response.parsed_body['location_name']).to be_nil
      expect(pins_for_events(author)).to_not have_key('Picnic')

      # Konnected all the same.
      expect(Kronk::AttachmentEffects.between('kalendar', event.id, 'map', theirs.id)).to exist
    end

    it 'reads the Places of a whole list' do
      linked = create_event('Picnic')
      link('kalendar', linked.id)
      create_event('Nowhere')

      get '/api/v1/events', headers: headers_for(author)

      names = response.parsed_body.to_h { |event| [event['title'], event['location_name']] }
      expect(names).to include('Picnic' => 'Fitzroy Gardens', 'Nowhere' => nil)
    end
  end

  describe 'map event pins' do
    def pins_for(user)
      get '/api/v1/map/events', headers: headers_for(user)
      expect(response).to have_http_status(200)
      response.parsed_body.index_by { |pin| pin['title'] }
    end

    it 'pins an event with no location at its Place' do
      picnic = create_event('Picnic')
      link('kalendar', picnic.id)
      EventRsvp.create!(event: picnic, account: stranger.account, status: :going)

      pin = pins_for(stranger)['Picnic']

      expect(pin).to include('location_name' => 'Fitzroy Gardens')
      expect(pin['lat']).to be_within(0.0001).of(-37.8136)
      expect(pin['lng']).to be_within(0.0001).of(144.9799)
      # Which Place it stands on, so the Map draws one marker for both.
      expect(pin['place']).to include('id' => place.id.to_s, 'name' => 'Fitzroy Gardens', 'url' => "/hub/map/places/#{place.id}")
    end

    # An event is on the Map only through its Place (decisions.md,
    # 2026-12-22): an old own location no longer moves or makes a pin.
    it 'pins an event at its Place, whatever its own old location says', :aggregate_failures do
      own = create_event('Own spot', location_url: 'https://www.openstreetmap.org/?mlat=-33.87&mlon=151.21')
      link('kalendar', own.id)

      pin = pins_for(author)['Own spot']
      expect(pin['place']).to include('id' => place.id.to_s)
      expect(pin['lat']).to be_within(0.0001).of(-37.8136)
    end

    it 'leaves out an event with only an old own location' do
      create_event('Old pin', location_url: 'https://www.openstreetmap.org/?mlat=-37.81&mlon=144.96')

      expect(pins_for(author)).to_not have_key('Old pin')
    end

    it "keeps to the event's reach" do
      hidden = create_event('Just me', visibility: 'mates')
      link('kalendar', hidden.id)
      EventRsvp.create!(event: hidden, account: stranger.account, status: :going)

      expect(pins_for(stranger)).to_not have_key('Just me')
      expect(pins_for(author)).to have_key('Just me')
    end

    it 'leaves out an event with neither a location nor a Place' do
      create_event('Nowhere')

      expect(pins_for(author)).to_not have_key('Nowhere')
    end
  end

  describe 'kars' do
    it "reads the Place when the kar has no location, and keeps a kar's own" do
      bare = Kar.create!(owner: author.account, title: 'Ute', make: 'Holden', model: 'Kingswood', year: 1976)
      own = Kar.create!(owner: author.account, title: 'Falcon', make: 'Ford', model: 'Falcon', year: 1972,
                        location_lat: -33.87, location_lng: 151.21, location_label: 'Sydney')
      link('karporn', bare.id)
      link('karporn', own.id)

      get "/api/v1/karporn/kars/#{bare.id}", headers: headers_for(author)
      expect(response.parsed_body['location']).to include('label' => 'Fitzroy Gardens', 'lat' => be_within(0.0001).of(-37.8136))
      expect(response.parsed_body['place_id']).to eq(place.id.to_s)

      get '/api/v1/karporn/kars', headers: headers_for(author), params: { scope: 'mine' }
      labels = response.parsed_body.to_h { |kar| [kar['title'], kar.dig('location', 'label')] }
      expect(labels).to eq('Ute' => 'Fitzroy Gardens', 'Falcon' => 'Sydney')
    end
  end

  describe 'wachuneed listings' do
    it "reads the Place's name when the listing has no location, and keeps a listing's own" do
      bare = Listing.create!(account: author.account, title: 'Red bike', category: 'goods', state: 'live')
      own = Listing.create!(account: author.account, title: 'Blue bike', category: 'goods', state: 'live', location: 'Carlton')
      link('wachuneed', bare.id)
      link('wachuneed', own.id)

      get "/api/v1/wachuneed/listings/#{bare.id}", headers: headers_for(author)
      expect(response.parsed_body['location']).to eq('Fitzroy Gardens')
      expect(response.parsed_body['place_id']).to eq(place.id.to_s)

      get '/api/v1/wachuneed/listings', headers: headers_for(author), params: { mine: true }
      locations = response.parsed_body.to_h { |listing| [listing['title'], listing['location']] }
      expect(locations).to eq('Red bike' => 'Fitzroy Gardens', 'Blue bike' => 'Carlton')
    end
  end
end
