# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Pages by name' do
  let(:user)    { Fabricate(:user) }
  let(:token)   { Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: 'read:statuses write:statuses') }
  let(:headers) { { 'Authorization' => "Bearer #{token.token}" } }
  let(:other)   { Fabricate(:account) }

  describe 'albums' do
    let!(:album) { Album.create!(owner: user.account, title: 'Beach Day', visibility: :public) }

    it 'opens by name, old name and number' do
      album.update!(title: 'Dune Walk')

      ['dune-walk', 'beach-day', album.id.to_s].each do |link|
        get "/api/v1/albutts/albums/#{link}", headers: headers

        expect(response).to have_http_status(200)
        expect(response.parsed_body['slug']).to eq 'dune-walk'
      end
    end

    it 'answers not found, not forbidden, for an album the viewer cannot see' do
      hidden = Album.create!(owner: other, title: 'Secret', visibility: :self_only)

      get "/api/v1/albutts/albums/#{hidden.slug}", headers: headers

      expect(response).to have_http_status(404)
    end
  end

  describe 'events' do
    it 'answers not found, not forbidden, for an invite-only event' do
      event = Event.create!(account: other, title: 'Party', start_time: 1.day.from_now, invite_only: true)

      get "/api/v1/events/#{event.slug}", headers: headers

      expect(response).to have_http_status(404)
    end

    it 'takes a new name when the title changes' do
      event = Event.create!(account: user.account, title: 'Picnic', start_time: 1.day.from_now)

      put "/api/v1/events/#{event.id}", headers: headers, params: { title: 'Swim' }

      expect(response.parsed_body['slug']).to eq 'swim'
      get '/api/v1/events/picnic', headers: headers
      expect(response.parsed_body['id']).to eq event.id.to_s
    end
  end

  describe 'emergences' do
    it 'opens by name and number' do
      project = Freethedream::Project.create!(owner: user.account, title: 'Community Garden')

      [project.slug, project.id.to_s].each do |link|
        get "/api/v1/freethedream/projects/#{link}", headers: headers

        expect(response).to have_http_status(200)
        expect(response.parsed_body['slug']).to eq 'community-garden'
      end
    end
  end

  describe 'listings' do
    it 'opens by name and number, and hides a draft' do
      listing = Listing.create!(account: other, title: 'Lemon Soap', category: 'goods', state: 'live')

      [listing.slug, listing.id.to_s].each do |link|
        get "/api/v1/wachuneed/listings/#{link}", headers: headers

        expect(response).to have_http_status(200)
        expect(response.parsed_body['slug']).to eq 'lemon-soap'
      end

      draft = Listing.create!(account: other, title: 'Not Yet', category: 'goods', state: 'draft')
      get "/api/v1/wachuneed/listings/#{draft.slug}", headers: headers
      expect(response).to have_http_status(404)
    end
  end

  describe 'emergence items' do
    it 'opens by name and number' do
      project = Freethedream::Project.create!(owner: user.account, title: 'Community Garden')
      item = Freethedream::Item.create!(root: project, owner: user.account, kind: :need, title: 'Gas bottle', quantity: 2)

      [item.slug, item.id.to_s].each do |link|
        get "/api/v1/freethedream/items/#{link}", headers: headers

        expect(response).to have_http_status(200)
        expect(response.parsed_body['slug']).to eq 'gas-bottle'
      end
    end
  end

  # Cinema, Library, Art, Karporn, Kronikles and Wachuneed brands joined
  # on 2026-12-13 (Tal: "the URL names posts as a count from one upwards").
  describe 'the korners that joined later' do
    it 'opens a film by name, old name and number, and hides one you cannot see' do
      film = Film.create!(owner: user.account, title: 'Harvest', visibility: :public)
      film.update!(title: 'Harvest Moon')

      ['harvest-moon', 'harvest', film.id.to_s].each do |link|
        get "/api/v1/cinema/films/#{link}", headers: headers

        expect(response).to have_http_status(200)
        expect(response.parsed_body['slug']).to eq 'harvest-moon'
      end

      hidden = Film.create!(owner: other, title: 'Private Cut', visibility: :self_only)
      get "/api/v1/cinema/films/#{hidden.slug}", headers: headers
      expect(response).to have_http_status(404)
    end

    it 'keeps a film out of the words Cinema uses for its own pages' do
      expect(Film.create!(owner: user.account, title: 'Mine', visibility: :public).slug).to eq 'mine-1'
    end

    it 'opens a Library book by name, and not one with no reflection you can see' do
      book = LibraryBook.find_or_make!(title: 'Kindred', author: 'Octavia E. Butler')
      reflection = LibraryReflection.create!(book: book, account: other, body: 'Dana and Rufus.')
      Library::PublishReflection.new(reflection, visibility: 'public').call

      get '/api/v1/library/books/kindred', headers: headers
      expect(response).to have_http_status(200)
      expect(response.parsed_body['slug']).to eq 'kindred'
      expect(response.parsed_body['reflections'].first['book_slug']).to eq 'kindred'

      hidden = LibraryBook.find_or_make!(title: 'Diary', author: 'Someone')
      hidden_reflection = LibraryReflection.create!(book: hidden, account: other, body: 'Mine.')
      Library::PublishReflection.new(hidden_reflection, visibility: 'self_only').call
      get '/api/v1/library/books/diary', headers: headers
      expect(response).to have_http_status(404)
    end

    it 'opens an Art piece, a kar and a Kronikle by name and number' do
      piece = ArtPiece.create!(owner: other, title: 'Coastline at Dusk', kind: :painting, visibility: :public)
      kar = Kar.create!(owner: other, title: 'Ute', make: 'Holden', model: 'Kingswood', year: 1976, visibility: :public)
      chronicle = Chronicle.create!(owner: other, title: 'Harvest Story', body: 'Once.', visibility: :public)

      {
        '/api/v1/art/pieces' => [piece, 'coastline-at-dusk'],
        '/api/v1/karporn/kars' => [kar, 'ute'],
        '/api/v1/kronikles/chronicles' => [chronicle, 'harvest-story'],
      }.each do |path, (record, slug)|
        [slug, record.id.to_s].each do |link|
          get "#{path}/#{link}", headers: headers

          expect(response).to have_http_status(200)
          expect(response.parsed_body['slug']).to eq slug
        end
      end
    end

    it 'answers not found, not forbidden, for an Art piece, a kar or a Kronikle you cannot see' do
      piece = ArtPiece.create!(owner: other, title: 'Study', kind: :drawing, visibility: :self_only)
      kar = Kar.create!(owner: other, title: 'Shed Find', make: 'Ford', model: 'Falcon', year: 1972, visibility: :self_only)
      chronicle = Chronicle.create!(owner: other, title: 'Diary', body: 'Mine.', visibility: :self_only)

      get "/api/v1/art/pieces/#{piece.slug}", headers: headers
      expect(response).to have_http_status(404)
      get "/api/v1/karporn/kars/#{kar.slug}", headers: headers
      expect(response).to have_http_status(404)
      get "/api/v1/kronikles/chronicles/#{chronicle.slug}", headers: headers
      expect(response).to have_http_status(404)
    end

    it 'opens a brand by its name, and not one from someone who blocks you' do
      brand = WachuneedBrand.create!(account: other, name: 'Fairphone', url: 'https://fairphone.example', why: 'Phones you can fix.')

      get '/api/v1/wachuneed/brands/fairphone', headers: headers
      expect(response).to have_http_status(200)
      expect(response.parsed_body['id']).to eq brand.id.to_s

      other.block!(user.account)
      get '/api/v1/wachuneed/brands/fairphone', headers: headers
      expect(response).to have_http_status(404)
    end
  end
end
