# frozen_string_literal: true

require 'rails_helper'

# Kustodians look after a Place (decisions.md, 2026-12-22, for Sites;
# docs/spaces/map.md, Kustodians): its maker first, then whoever a
# Kustodian invites and who accepts. What they Konnect it to counts toward
# who sees it; while one is still here, it stays as it was.
RSpec.describe 'Map place Kustodians' do
  let(:maker)    { Fabricate(:user) }
  let(:mate)     { Fabricate(:user) }
  let(:stranger) { Fabricate(:user) }
  let(:place) do
    MapPlace.create!(name: 'River flats', address: 'Back road', latitude: -36.5, longitude: 146.9, account: maker.account)
  end

  before do
    maker.account.follow!(mate.account)
    mate.account.follow!(maker.account)
  end

  def headers_for(user)
    token = Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: 'read write')
    { 'Authorization' => "Bearer #{token.token}" }
  end

  def public_event_by(user)
    status = Fabricate(:status, account: user.account, visibility: :public)
    Event.create!(account: user.account, title: 'Working bee', status: status, start_time: 2.days.from_now)
  end

  def konnect(record, by:)
    KornerAttachment.create!(source_slug: 'kalendar', source_id: record.id, target_slug: 'map', target_id: place.id,
                             kind: 'link', created_by_account: by.account)
  end

  def invite(user, by: maker)
    post "/api/v1/map/places/#{place.id}/kustodians", headers: headers_for(by), params: { account_id: user.account.id }
  end

  def accept(user)
    post "/api/v1/map/places/#{place.id}/kustodians/accept", headers: headers_for(user)
  end

  it 'makes its maker its first Kustodian' do
    expect(place.kustodian?(maker.account)).to be true
    expect(place.kustodianships.sole).to have_attributes(account_id: maker.account.id, accepted_at: be_present)
  end

  describe 'inviting' do
    it 'invites a Mate, who sees the Place to say yes, and looks after it once they do', :aggregate_failures do
      allow(Kronk::KornerEvents).to receive(:publish).and_call_original

      invite(mate)
      expect(response).to have_http_status(200)
      expect(Kronk::KornerEvents).to have_received(:publish)
        .with('map.place.kustodian_invited', actor_account_id: maker.account.id, recipient_account_id: mate.account.id, place_id: place.id)

      get "/api/v1/map/places/#{place.id}", headers: headers_for(mate)
      expect(response.parsed_body).to include('is_owner' => false, 'kustodian_invited' => true)

      accept(mate)
      expect(response).to have_http_status(200)
      patch "/api/v1/map/places/#{place.id}", headers: headers_for(mate), params: { name: 'River flats camp' }
      expect(response).to have_http_status(200)
      expect(place.reload.name).to eq 'River flats camp'
    end

    it "doesn't invite a stranger who can't see the Place" do
      invite(stranger)

      expect(response).to have_http_status(403)
      expect(place.kustodianships.count).to eq 1
    end

    it 'lets only a Kustodian invite, and shows open invites only to Kustodians and the invitee', :aggregate_failures do
      konnect(public_event_by(maker), by: maker)
      invite(stranger, by: mate)
      expect(response).to have_http_status(403)

      invite(mate)
      get "/api/v1/map/places/#{place.id}/kustodians", headers: headers_for(stranger)
      expect(response.parsed_body.pluck('accepted')).to eq [true]
      get "/api/v1/map/places/#{place.id}/kustodians", headers: headers_for(maker)
      expect(response.parsed_body.pluck('accepted')).to eq [true, false]
    end
  end

  describe 'who sees it' do
    it "counts what any Kustodian Konnects it to, but not someone else's link", :aggregate_failures do
      konnect(public_event_by(stranger), by: stranger)
      get "/api/v1/map/places/#{place.id}", headers: headers_for(stranger)
      expect(response).to have_http_status(404)

      invite(mate)
      accept(mate)
      konnect(public_event_by(mate), by: mate)
      get "/api/v1/map/places/#{place.id}", headers: headers_for(stranger)
      expect(response).to have_http_status(200)
    end

    it "stays as it was while another Kustodian is here, though its maker isn't", :aggregate_failures do
      invite(mate)
      accept(mate)
      konnect(public_event_by(mate), by: mate)
      maker.account.suspend!

      get "/api/v1/map/places/#{place.id}", headers: headers_for(stranger)
      expect(response).to have_http_status(200)
      get '/api/v1/map/places', headers: headers_for(stranger), params: { q: 'River' }
      expect(response.parsed_body.pluck('name')).to eq ['River flats']
    end
  end

  it "stays with its other Kustodians when its maker's account is deleted", :aggregate_failures do
    invite(mate)
    accept(mate)
    lonely = MapPlace.create!(name: 'Back shed', latitude: -36.6, longitude: 146.8, account: maker.account)

    DeleteAccountService.new.call(maker.account)

    expect(place.reload).to have_attributes(account_id: nil)
    expect(place.kustodian?(mate.account)).to be true
    expect(MapPlace.exists?(lonely.id)).to be false
  end

  describe 'stepping down' do
    it "keeps the last Kustodian until there's someone to hand over to", :aggregate_failures do
      delete "/api/v1/map/places/#{place.id}/kustodians/#{maker.account.id}", headers: headers_for(maker)
      expect(response).to have_http_status(422)

      invite(mate)
      accept(mate)
      delete "/api/v1/map/places/#{place.id}/kustodians/#{maker.account.id}", headers: headers_for(maker)
      expect(response).to have_http_status(200)
      expect(place.kustodian?(maker.account)).to be false
    end

    it 'lets a Kustodian take back an open invite, but not take another Kustodian off', :aggregate_failures do
      invite(mate)
      delete "/api/v1/map/places/#{place.id}/kustodians/#{mate.account.id}", headers: headers_for(maker)
      expect(response).to have_http_status(200)

      invite(mate)
      accept(mate)
      delete "/api/v1/map/places/#{place.id}/kustodians/#{maker.account.id}", headers: headers_for(mate)
      expect(response).to have_http_status(403)
    end
  end
end
