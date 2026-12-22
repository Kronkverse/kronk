# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db', 'migrate', '20261222140000_move_remaining_event_pins_into_places.rb')

# An event is on the Map only through a Place (decisions.md, 2026-12-22), so
# every event still pinned only by its own old link gets one, its host's,
# with its host as Kustodian.
RSpec.describe MoveRemainingEventPinsIntoPlaces do
  let(:host) { Fabricate(:account) }
  let(:pin_url) { 'https://www.openstreetmap.org/?mlat=-37.8131&mlon=144.9799#map=16/-37.8131/144.9799' }

  def run!
    migration = described_class.new
    migration.suppress_messages { migration.up }
  end

  def event_with(location_name:, location_url: pin_url)
    status = Fabricate(:status, account: host, visibility: :public)
    Event.create!(account: host, title: 'Picnic', status: status, start_time: 2.days.from_now,
                  location_name: location_name, location_url: location_url)
  end

  it "gives an old-pinned event its host's Place, looked after by its host", :aggregate_failures do
    event = event_with(location_name: 'Fitzroy Gardens')

    run!

    place = event.reload.konnected_place
    expect(place).to have_attributes(name: 'Fitzroy Gardens', account_id: host.id)
    expect(place.latitude.to_f).to be_within(0.000001).of(-37.8131)
    expect(place.kustodian?(host)).to be true
  end

  it 'leaves an event that already has a Place, and does nothing on a second run' do
    event = event_with(location_name: 'Fitzroy Gardens')
    run!

    expect { run! }.to_not(change { [MapPlace.count, KornerAttachment.count, MapPlaceKustodian.count] })
    expect(event.reload.konnected_place).to be_present
  end
end
