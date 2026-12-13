# frozen_string_literal: true

require 'rails_helper'

# The Library's data and API (docs/spaces/library.md): one page per book,
# one reflection per person per book, a book seen only through reflections
# the viewer can see, and Ask to borrow.
RSpec.describe 'Library' do
  let(:alice) { Fabricate(:user) }
  let(:bob)   { Fabricate(:user) }
  let(:carol) { Fabricate(:user) }

  def headers_for(user)
    token = Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: 'read write')
    { 'Authorization' => "Bearer #{token.token}" }
  end

  def mate!(one, two)
    one.account.follow!(two.account)
    two.account.follow!(one.account)
  end

  def reflect(user, title: 'The Dispossessed', author: 'Ursula K. Le Guin', visibility: 'public', body: 'Anarres stays with me.', lendable: false)
    post '/api/v1/library/reflections', headers: headers_for(user),
                                        params: { book: { title: title, author: author }, visibility: visibility,
                                                  reflection: { body: body, lendable: lendable } }
    response.parsed_body
  end

  def book_ids_for(user, **params)
    get '/api/v1/library/books', headers: headers_for(user), params: params
    response.parsed_body.pluck('id')
  end

  describe 'adding a book' do
    it 'makes the book and the reflection, and posts it to the feed at its reach' do
      created = reflect(alice, visibility: 'mates')

      expect(response).to have_http_status(201)
      reflection = LibraryReflection.find(created['id'])
      expect(reflection.book).to have_attributes(title: 'The Dispossessed', author: 'Ursula K. Le Guin')
      expect(reflection.status).to have_attributes(visibility: 'mates', source_korner: 'library')
      expect(created).to include('body' => 'Anarres stays with me.', 'visibility' => 'mates', 'is_owner' => true)
    end

    it 'puts a second person on the same page, whatever the case and punctuation' do
      first = reflect(alice)
      second = reflect(bob, title: 'the dispossessed', author: 'Ursula K Le Guin')

      expect(second['book_id']).to eq first['book_id']
      expect(LibraryBook.count).to eq 1
    end

    it 'refuses a second reflection by the same person, naming the first' do
      first = reflect(alice)
      reflect(alice, title: 'THE DISPOSSESSED')

      expect(response).to have_http_status(422)
      expect(response.parsed_body).to include('error' => 'already_reflected', 'reflection_id' => first['id'], 'book_id' => first['book_id'])
    end

    it 'needs an author' do
      reflect(alice, author: '')

      expect(response).to have_http_status(422)
      expect(LibraryBook.count).to eq 0
    end

    it 'leaves no book behind when the reflection is refused' do
      reflect(alice, body: 'x' * (LibraryReflection::BODY_MAX + 1))

      expect(response).to have_http_status(422)
      expect(LibraryBook.count).to eq 0
    end

    it 'adds to a book picked by id only if the writer can see it' do
      hidden = reflect(alice, visibility: 'mates')

      post '/api/v1/library/reflections', headers: headers_for(bob), params: { book_id: hidden['book_id'], reflection: { body: 'Hm' } }
      expect(response).to have_http_status(404)
    end
  end

  describe 'who sees a book' do
    it 'shows a book nobody else can see to nobody but its reader' do
      created = reflect(alice, visibility: 'mates')

      get "/api/v1/library/books/#{created['book_id']}", headers: headers_for(bob)
      expect(response).to have_http_status(404)
      expect(book_ids_for(bob)).to be_empty
      expect(book_ids_for(bob, q: 'dispossessed')).to be_empty

      expect(book_ids_for(alice)).to eq [created['book_id']]
    end

    # Me is quiet, not hidden (decisions.md, 2026-12-13).
    it 'shows a Me book to whoever can see its reader’s profile, and puts it in no feed', :inline_jobs do
      mate!(alice, bob)
      created = reflect(alice, visibility: 'self_only')
      status = LibraryReflection.find(created['id']).status

      expect(status).to have_attributes(visibility: 'self_only', profile_account_id: alice.account.id)
      expect(book_ids_for(carol)).to eq [created['book_id']]
      expect(HomeFeed.new(bob.account).get(40).map(&:id)).to_not include(status.id)

      alice.account.update!(profile_visibility: :mates)
      expect(book_ids_for(carol)).to be_empty
      expect(book_ids_for(bob)).to eq [created['book_id']]
    end

    it 'shows a Mates book to a Mate and not to a stranger' do
      mate!(alice, bob)
      created = reflect(alice, visibility: 'mates')

      expect(book_ids_for(bob)).to eq [created['book_id']]
      expect(book_ids_for(carol)).to be_empty
    end

    it 'quietly joins a book only someone else can see, and counts only what each can see' do
      hidden = reflect(alice, visibility: 'mates')
      mine = reflect(bob)

      expect(mine['book_id']).to eq hidden['book_id']

      get "/api/v1/library/books/#{mine['book_id']}", headers: headers_for(bob)
      expect(response.parsed_body['reflection_count']).to eq 1
      expect(response.parsed_body['reflections'].pluck('id')).to eq [mine['id']]

      get "/api/v1/library/books/#{mine['book_id']}", headers: headers_for(alice)
      expect(response.parsed_body['reflection_count']).to eq 2
    end

    it 'shows the faces of only the reflectors the viewer can see, on the grid and the page' do
      hidden = reflect(alice, visibility: 'mates')
      reflect(bob)

      get '/api/v1/library/books', headers: headers_for(carol)
      expect(response.parsed_body.first['reflectors'].pluck('acct')).to eq [bob.account.username]

      get "/api/v1/library/books/#{hidden['book_id']}", headers: headers_for(alice)
      expect(response.parsed_body['reflectors'].pluck('acct')).to eq [bob.account.username, alice.account.username]
      expect(response.parsed_body['reflectors'].first.keys).to contain_exactly('id', 'acct', 'display_name', 'avatar')
    end

    it 'sends the first six faces of a busy book, and the count of all' do
      users = Array.new(7) { Fabricate(:user) }
      users.each { |user| reflect(user) }

      get '/api/v1/library/books', headers: headers_for(alice)
      expect(response.parsed_body.first).to include('reflection_count' => 7)
      expect(response.parsed_body.first['reflectors'].size).to eq 6
    end

    it 'narrows the directory to mine and to Mates' do
      mate!(alice, bob)
      alices = reflect(alice)
      carols = reflect(carol, title: 'Kindred', author: 'Octavia E. Butler')

      expect(book_ids_for(bob)).to contain_exactly(alices['book_id'], carols['book_id'])
      expect(book_ids_for(bob, scope: 'mates')).to eq [alices['book_id']]
      expect(book_ids_for(carol, scope: 'mine')).to eq [carols['book_id']]
    end
  end

  describe 'finding a book as you type' do
    it 'matches part of a title or an author, among the books the viewer can see' do
      kindred = reflect(alice, title: 'Kindred', author: 'Octavia E. Butler')
      reflect(alice, title: 'Parable of the Sower', author: 'Octavia E. Butler', visibility: 'mates')

      expect(book_ids_for(bob, q: 'kindr')).to eq [kindred['book_id']]
      expect(book_ids_for(bob, q: 'octavia')).to eq [kindred['book_id']]
    end
  end

  describe 'editing and deleting' do
    it 'lets the writer add to the reflection and switch lending, and nobody else' do
      created = reflect(alice)

      patch "/api/v1/library/reflections/#{created['id']}", headers: headers_for(alice),
                                                            params: { reflection: { body: 'Read it again.', lendable: true } }
      expect(response.parsed_body).to include('body' => 'Read it again.', 'lendable' => true)

      patch "/api/v1/library/reflections/#{created['id']}", headers: headers_for(bob), params: { reflection: { body: 'Mine now' } }
      expect(response).to have_http_status(403)
    end

    it 'takes the feed post with it, and the book with the last reflection' do
      first = reflect(alice)
      second = reflect(bob)
      status_id = LibraryReflection.find(first['id']).status_id

      delete "/api/v1/library/reflections/#{first['id']}", headers: headers_for(alice)
      expect(response).to have_http_status(200)
      expect(Status.find_by(id: status_id)).to be_nil
      expect(LibraryBook.exists?(first['book_id'])).to be true

      delete "/api/v1/library/reflections/#{second['id']}", headers: headers_for(bob)
      expect(LibraryBook.exists?(first['book_id'])).to be false
    end
  end

  describe 'photos' do
    it 'takes the writer’s own upload and refuses someone else’s' do
      created = reflect(alice)
      own = Fabricate(:media_attachment, account: alice.account)
      theirs = Fabricate(:media_attachment, account: bob.account)

      post "/api/v1/library/reflections/#{created['id']}/photos", headers: headers_for(alice), params: { photo: { media_id: own.id } }
      expect(response).to have_http_status(201)

      post "/api/v1/library/reflections/#{created['id']}/photos", headers: headers_for(alice), params: { photo: { media_id: theirs.id } }
      expect(response).to have_http_status(422)
    end

    # docs/spaces/library.md, Photos: a book's photos come in with the
    # reflection it was added with, show as the book's and never under a
    # reflection, and are seen by whoever can see that reflection.
    it 'shows them as the book’s, not the reflection’s, to whoever can see the reflection they came with' do
      mate!(alice, bob)
      created = reflect(alice, visibility: 'mates')
      own = Fabricate(:media_attachment, account: alice.account)
      post "/api/v1/library/reflections/#{created['id']}/photos", headers: headers_for(alice), params: { photo: { media_id: own.id } }
      reflect(carol, visibility: 'public', body: 'Mine too.')

      get "/api/v1/library/books/#{created['book_slug']}", headers: headers_for(bob)
      expect(response.parsed_body['photos'].size).to eq 1
      expect(response.parsed_body['cover_url']).to eq response.parsed_body['photos'].first['url']
      expect(response.parsed_body['reflections']).to all(satisfy { |reflection| !reflection.key?('photos') })

      get "/api/v1/library/books/#{created['book_slug']}", headers: headers_for(carol)
      expect(response.parsed_body['photos']).to eq []
      expect(response.parsed_body['cover_url']).to be_nil
    end

    it 'puts the book’s cover on a later reflection’s card, for someone who can see the photo' do
      created = reflect(alice)
      own = Fabricate(:media_attachment, account: alice.account)
      post "/api/v1/library/reflections/#{created['id']}/photos", headers: headers_for(alice), params: { photo: { media_id: own.id } }
      later = LibraryReflection.find(reflect(bob, body: 'Me too.')['id'])

      card = REST::LibraryReflectionSummarySerializer.new(later, scope: carol, scope_name: :current_user).as_json
      expect(card[:cover_url]).to be_present
    end
  end

  describe 'Ask to borrow' do
    def ask(user, lender, reflection_id, body: 'Could I borrow it?')
      post '/api/v1/nudges/conversations', headers: headers_for(user), params: { account_id: lender.account.id, library_reflection_id: reflection_id }
      opened = response.status
      return [opened, nil] unless opened == 200

      post "/api/v1/nudges/conversations/#{response.parsed_body['id']}/messages", headers: headers_for(user),
                                                                                  params: { body: body, library_reflection_id: reflection_id }
      [opened, response.status]
    end

    it 'lets a non-Mate who can see a lendable reflection write to its writer, with the book in the message' do
      created = reflect(alice, lendable: true)

      expect(ask(bob, alice, created['id'])).to eq [200, 201]
      expect(response.parsed_body['body']).to include('Could I borrow it?', "/hub/library/#{created['book_slug']}")
    end

    it 'does not open a chat about a reflection that is not lendable' do
      created = reflect(alice)

      expect(ask(bob, alice, created['id']).first).to eq 403
    end

    it 'does not open a chat about a lendable reflection the asker cannot see' do
      created = reflect(alice, visibility: 'mates', lendable: true)

      expect(ask(bob, alice, created['id']).first).to eq 403
    end

    it 'does not open general messaging' do
      created = reflect(alice, lendable: true)
      post '/api/v1/nudges/conversations', headers: headers_for(bob), params: { account_id: alice.account.id, library_reflection_id: created['id'] }
      conversation_id = response.parsed_body['id']

      post "/api/v1/nudges/conversations/#{conversation_id}/messages", headers: headers_for(bob), params: { body: 'Hi' }
      expect(response).to have_http_status(403)
    end
  end

  describe 'a shared link to a book' do
    it 'draws the book for someone who can see it, and nothing for someone who cannot' do
      mate!(alice, bob)
      created = reflect(alice, visibility: 'mates')
      path = "/hub/library/#{created['book_slug']}"

      get '/api/v1/link_previews', headers: headers_for(bob), params: { urls: [path] }
      expect(response.parsed_body.first['preview']).to include('title' => 'The Dispossessed')

      get '/api/v1/link_previews', headers: headers_for(carol), params: { urls: [path] }
      expect(response.parsed_body.first['preview']).to be_nil
    end
  end

  describe 'the feed post' do
    it 'carries the reflection to those who can see it' do
      mate!(alice, bob)
      created = reflect(alice, visibility: 'mates')
      status = LibraryReflection.find(created['id']).status

      get "/api/v1/statuses/#{status.id}", headers: headers_for(bob)
      expect(response.parsed_body['library_reflection']).to include('title' => 'The Dispossessed', 'book_id' => created['book_id'])
    end
  end
end
