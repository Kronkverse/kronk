# frozen_string_literal: true

require 'rails_helper'

# Attaching between korners with the real manifests: every korner whose
# records can be linked can link out too (decisions.md, 2026-10-21), whoever
# looks after a record decides what it links to, and links show at both ends.
RSpec.describe 'Attachments across korners' do
  let(:user)  { Fabricate(:user) }
  let(:other) { Fabricate(:user) }
  let(:token) { Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: 'read:statuses write:statuses') }
  let(:headers) { { 'Authorization' => "Bearer #{token.token}" } }

  let(:album) { Album.create!(owner: user.account, title: 'Roadtrip', visibility: :public) }
  let(:event) { Event.create!(account: other.account, title: 'Build a shed', start_time: 2.days.from_now, end_time: 2.days.from_now + 2.hours) }

  before { Kronk::KornerRegistry.reload! }

  def attach(source_slug, source, target_slug, target)
    post '/api/v1/attachments', headers: headers, params: {
      source_slug: source_slug, source_id: source.id, target_slug: target_slug, target_id: target.id, kind: 'link'
    }
  end

  # Opt-out, not opt-in: a korner with records takes links, or its manifest
  # says why not (`no_attachments:`). A new korner that does neither fails
  # here, with what to add.
  it 'has every korner with records either take links or say why not' do
    gaps = Kronk::KornerRegistry.all.flat_map { |manifest| Kronk::KornerRecords.attachment_gaps(manifest) }

    expect(gaps).to be_empty, gaps.join("\n")
    expect(Kronk::KornerRegistry.all.select { |m| m.no_attachments.present? }.map(&:slug)).to contain_exactly('inflow', 'klot', 'kollection', 'library', 'moments', 'nudges', 'rose')
  end

  it 'lets an album link to an event, shown from both ends at its real page' do
    event.update!(account: user.account)
    attach('albutts', album, 'kalendar', event)
    expect(response).to have_http_status(200)
    expect(response.parsed_body['target']).to include('title' => 'Build a shed')

    get "/api/v1/attachments?target=kalendar/#{event.id}", headers: headers
    expect(response.parsed_body.map { |row| row['source']['url'] }).to eq(["/hub/albutts/albums/#{album.slug}"])
  end

  it 'lets whoever hosts an event link it, and nobody else' do
    album.update!(owner: other.account)
    attach('kalendar', event, 'albutts', album)
    expect(response).to have_http_status(403)

    event.update!(account: user.account)
    album.update!(owner: user.account)
    attach('kalendar', event, 'albutts', album)
    expect(response).to have_http_status(200)
  end

  # The Konnect grid (decisions.md, 2026-11-08): works don't Konnect to
  # works, and Kommons proposals Konnect to nothing for now.
  it 'refuses a pair the Konnect grid leaves out' do
    proposal = Fabricate(:proposal, created_by_account: user.account, title: 'Build a shed')
    attach('albutts', album, 'kommons', proposal)
    expect(response).to have_http_status(422)

    attach('albutts', album, 'booth', Fabricate(:booth_set, account: user.account))
    expect(response).to have_http_status(422)
  end

  it 'lets a Booth set link to the Art on its cover' do
    piece = ArtPiece.create!(owner: user.account, title: 'Cover')
    attach('booth', Fabricate(:booth_set, account: user.account), 'art', piece)
    expect(response).to have_http_status(200)
  end

  it 'lets anyone in a Krew link it' do
    krew = Krew.create!(slug: 'shedders', name: 'Shedders', access: 'open')
    attach('krew', krew, 'albutts', album)
    expect(response).to have_http_status(403)

    krew.krew_memberships.create!(account: user.account, role: 'member', source: 'direct')
    attach('krew', krew, 'albutts', album)
    expect(response).to have_http_status(200)
    expect(response.parsed_body['source']['url']).to eq('/hub/krew/shedders')
  end

  it 'refuses to link a record to another in its own korner' do
    attach('albutts', album, 'albutts', Album.create!(owner: user.account, title: 'Second trip', visibility: :public))
    expect(response).to have_http_status(422)
  end

  it 'takes the links away when either end is deleted' do
    event.update!(account: user.account)
    attach('albutts', album, 'kalendar', event)
    expect { event.destroy! }.to change(KornerAttachment, :count).by(-1)

    krew = Krew.create!(slug: 'shedders', name: 'Shedders', access: 'open')
    krew.krew_memberships.create!(account: user.account, role: 'member', source: 'direct')
    attach('albutts', album, 'krew', krew)
    expect { album.destroy! }.to change(KornerAttachment, :count).by(-1)
  end

  it 'Konnects two records once, whichever way round' do
    event.update!(account: user.account)
    attach('albutts', album, 'kalendar', event)
    expect(response).to have_http_status(200)

    expect { attach('kalendar', event, 'albutts', album) }.to_not change(KornerAttachment, :count)
    expect(response).to have_http_status(422)
    expect(response.parsed_body['error']).to eq('Already Konnected')
  end

  describe 'changing or removing a link you have nothing to do with' do
    let(:owner_token) { Fabricate(:accessible_access_token, resource_owner_id: other.id, scopes: 'read:statuses write:statuses') }
    let(:hidden_album) { Album.create!(owner: other.account, title: 'Secret plans', visibility: :self_only) }
    let!(:link) do
      KornerAttachment.create!(source_slug: 'albutts', source_id: hidden_album.id, target_slug: 'kalendar', target_id: event.id,
                               kind: 'link', created_by_account: other.account)
    end

    it "answers 404 to clearing Same as on a link it can't see, and sends neither end" do
      patch "/api/v1/attachments/#{link.id}", headers: headers, params: { audience_follows: nil }

      expect(response).to have_http_status(404)
      expect(response.body).to_not include('Secret plans')
      expect(response.body).to_not include('Build a shed')
    end

    it 'answers 403 to changing a link it can see but looks after neither end of' do
      hidden_album.update!(visibility: :public)
      EventInvitation.create!(event: event, account: user.account, invited_by: other.account)
      patch "/api/v1/attachments/#{link.id}", headers: headers, params: { audience_follows: nil }

      expect(response).to have_http_status(403)
      expect(response.body).to_not include('Secret plans')
    end

    it "answers 404 to removing a link it can't see" do
      expect { delete "/api/v1/attachments/#{link.id}", headers: headers }.to_not change(KornerAttachment, :count)
      expect(response).to have_http_status(404)
    end

    it 'still lets the owner of an end clear it' do
      patch "/api/v1/attachments/#{link.id}", headers: { 'Authorization' => "Bearer #{owner_token.token}" }, params: { audience_follows: nil }

      expect(response).to have_http_status(200)
      expect(response.parsed_body['source']['title']).to eq('Secret plans')
    end
  end

  describe 'searching for something to attach' do
    it 'finds proposals, which it could not before' do
      Fabricate(:proposal, created_by_account: other.account, title: 'Build a shed')
      get '/api/v1/attachments/candidates?korner=kommons&q=shed', headers: headers
      expect(response.parsed_body.pluck('title')).to eq(['Build a shed'])
    end

    it 'finds an invite-only Krew only for its members' do
      krew = Krew.create!(slug: 'quiet', name: 'Quiet ones', access: 'invite_only')
      get '/api/v1/attachments/candidates?korner=krew&q=quiet', headers: headers
      expect(response.parsed_body).to be_empty

      krew.krew_memberships.create!(account: user.account, role: 'member', source: 'direct')
      get '/api/v1/attachments/candidates?korner=krew&q=quiet', headers: headers
      expect(response.parsed_body.pluck('title')).to eq(['Quiet ones'])
    end

    it 'finds nothing in a korner that takes no links' do
      get '/api/v1/attachments/candidates?korner=klot', headers: headers
      expect(response).to have_http_status(200)
      expect(response.parsed_body).to be_empty
    end
  end
end
