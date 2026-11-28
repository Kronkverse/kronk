# frozen_string_literal: true

require 'rails_helper'

# A project's Overview: its cover, the Kalendar event it happens at, who's
# in it and what each is on, and inviting people to have a look (docs/spaces/freethedream.md).
RSpec.describe 'API V1 FreeTheDream overview' do
  let(:alice) { Fabricate(:user) }
  let(:bob)   { Fabricate(:user) }
  let(:cara)  { Fabricate(:user) }
  let!(:doof) { api(alice, :post, '/freethedream/projects', project: { title: 'Mini Doof', krew_id: Fabricate(:krew, seeded_by: alice.account).id }) }

  def headers_for(user)
    token = Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: 'read:statuses write:statuses')
    { 'Authorization' => "Bearer #{token.token}" }
  end

  def api(user, verb, path, params = {})
    public_send(verb, "/api/v1#{path}", params: params, headers: headers_for(user), as: :json)
    response.parsed_body
  end

  def event_by(user, title)
    Event.create!(account: user.account, title: title, start_time: 10.days.from_now, end_time: 11.days.from_now,
                  location_name: 'Back paddock', location_url: 'https://www.openstreetmap.org/?mlat=-28.5&mlon=153.5#map=15/-28.5/153.5')
  end

  def link(user, event)
    api(user, :post, '/attachments', source_slug: 'kalendar', source_id: event.id, target_slug: 'freethedream', target_id: doof['id'].to_i, kind: 'link')
  end

  describe 'the event' do
    it 'shows the Kalendar event the owner linked', :aggregate_failures do
      event = event_by(alice, 'Mini Doof weekend')
      expect(link(alice, event)).to include('target_slug' => 'freethedream')

      body = api(alice, :get, "/freethedream/projects/#{doof['id']}")
      expect(body['event']).to include('id' => event.id.to_s, 'title' => 'Mini Doof weekend', 'location_name' => 'Back paddock', 'can_unlink' => true)
      expect(body['can']).to include('link_event' => true)
    end

    it 'ignores an event linked by someone outside the project' do
      link(cara, event_by(cara, 'Not ours'))
      expect(api(alice, :get, "/freethedream/projects/#{doof['id']}")['event']).to be_nil
    end

    # docs/spaces/freethedream.md, Getting together: anyone in the projekt
    # can make one, for it or for one Komponent, and the projekt lists its
    # Komponents' events too, soonest first, until they're over.
    it "gets people together: anyone's event, for a Komponent, on the projekt too", :aggregate_failures do
      api(bob, :post, "/freethedream/projects/#{doof['id']}/join")
      sound = api(bob, :post, '/freethedream/projects', project: { title: 'Sound', parent_id: doof['id'] })
      expect(api(bob, :get, "/freethedream/projects/#{sound['id']}")['can']).to include('link_event' => true)

      jam = event_by(bob, 'Sound jam')
      jam.update!(start_time: 3.days.from_now, end_time: 3.days.from_now + 2.hours)
      api(bob, :post, '/attachments', source_slug: 'kalendar', source_id: jam.id, target_slug: 'freethedream', target_id: sound['id'].to_i, kind: 'link')
      link(bob, event_by(bob, 'Mini Doof weekend'))
      over = event_by(bob, 'Last year')
      over.update!(start_time: 2.days.ago, end_time: 1.day.ago)
      link(bob, over)

      events = api(bob, :get, "/freethedream/projects/#{doof['id']}")['events']
      expect(events.pluck('title')).to eq ['Sound jam', 'Mini Doof weekend']
      expect(events.first['for']).to include('id' => sound['id'], 'title' => 'Sound')
      expect(events.last['for']).to be_nil

      on_sound = api(bob, :get, "/freethedream/projects/#{sound['id']}")['events']
      expect(on_sound.pluck('title')).to eq ['Sound jam']
      expect(on_sound.first['for']).to be_nil
    end
  end

  # docs/spaces/freethedream.md, Joining a Komponent.
  describe 'joining a Komponent' do
    let(:sound) do
      api(bob, :post, "/freethedream/projects/#{doof['id']}/join")
      api(bob, :post, '/freethedream/projects', project: { title: 'Sound', parent_id: doof['id'] })
    end
    let(:heard) { [] }

    before do
      allow(Kronk::KornerEvents).to receive(:publish).and_wrap_original do |original, name, **payload|
        heard << [name, payload[:recipient_account_id]] if name.start_with?('freethedream.gang.')
        original.call(name, **payload)
      end
    end

    it 'is one tap for someone in the projekt, and shows on the Komponent and its tile', :aggregate_failures do
      expect(api(alice, :get, "/freethedream/projects/#{sound['id']}")).to include('in_gang' => false, 'can' => include('join_gang' => true))

      expect(api(alice, :post, "/freethedream/projects/#{sound['id']}/join_gang")['in_gang']).to be true
      expect(api(alice, :get, "/freethedream/projects/#{doof['id']}")['sections'].first).to include('title' => 'Sound', 'joined' => true)

      expect(api(alice, :post, "/freethedream/projects/#{sound['id']}/leave_gang")['in_gang']).to be false
    end

    it 'puts whoever made it in it, so they see Joined rather than Join', :aggregate_failures do
      expect(sound).to include('in_gang' => true)
      expect(api(bob, :get, "/freethedream/projects/#{doof['id']}")['sections'].first).to include('title' => 'Sound', 'joined' => true)
      expect(api(alice, :get, "/freethedream/projects/#{sound['id']}")['in_gang']).to be false
    end

    it "is only for someone in the projekt, and only a Komponent's", :aggregate_failures do
      api(cara, :post, "/freethedream/projects/#{sound['id']}/join_gang")
      expect(response).to have_http_status(403)
      expect(api(alice, :get, "/freethedream/projects/#{doof['id']}")['can']).to include('join_gang' => false)
      api(alice, :post, "/freethedream/projects/#{doof['id']}/join_gang")
      expect(response).to have_http_status(403)
    end

    it 'tells who joined when people talk in it or add to it, not the one who did', :aggregate_failures do
      api(alice, :post, "/freethedream/projects/#{sound['id']}/join_gang")
      api(bob, :post, "/freethedream/projects/#{sound['id']}/join_gang")

      api(bob, :post, '/freethedream/comments', subject_type: 'project', subject_id: sound['id'], body: 'Who has a PA?')
      api(bob, :post, '/freethedream/items', item: { project_id: sound['id'], kind: 'need', title: 'PA system', quantity: 1 })

      expect(heard).to contain_exactly(['freethedream.gang.talked', alice.account.id], ['freethedream.gang.updated', alice.account.id])
    end

    # Kommons "Invite people" (2026-11-28): they're told, and join themselves.
    it 'asks people in the projekt into it with a Nudge, and nobody else', :aggregate_failures do
      dan = Fabricate(:user)
      api(dan, :post, "/freethedream/projects/#{doof['id']}/join")
      expect(api(alice, :get, "/freethedream/projects/#{sound['id']}")).to include('gang_member_ids' => [bob.account_id.to_s], 'can' => include('invite_gang' => true))

      body = api(alice, :post, "/freethedream/projects/#{sound['id']}/invite_gang",
                 account_ids: [bob.account_id, cara.account_id, dan.account_id, alice.account_id])
      expect(body['invited']).to eq [dan.account_id.to_s]
      expect(heard).to eq [['freethedream.gang.invited', dan.account_id]]
      nudge = Nudges::Event.where(source_korner_slug: 'freethedream', verb: 'gang_invited')
      expect(nudge.pluck(:actor_account_id, :recipient_account_id, :source_id)).to eq [[alice.account_id, dan.account_id, sound['id'].to_i]]
      expect(api(dan, :get, "/freethedream/projects/#{sound['id']}")['in_gang']).to be false
    end

    it 'takes invites only from someone in the projekt, and only into a Komponent', :aggregate_failures do
      api(cara, :post, "/freethedream/projects/#{sound['id']}/invite_gang", account_ids: [alice.account_id])
      expect(response).to have_http_status(403)
      api(alice, :post, "/freethedream/projects/#{doof['id']}/invite_gang", account_ids: [bob.account_id])
      expect(response).to have_http_status(403)
      expect(heard).to be_empty
    end
  end

  describe 'the cover' do
    it 'takes an image the owner uploaded' do
      media = Fabricate(:media_attachment, account: alice.account)
      body = api(alice, :put, "/freethedream/projects/#{doof['id']}", project: { cover_media_attachment_id: media.id })
      expect(body['cover']).to include('id' => media.id.to_s)
    end

    it "shows on the list, or the linked event's image when there's none", :aggregate_failures do
      event = event_by(alice, 'Mini Doof weekend')
      event.update!(image: Fabricate(:media_attachment, account: alice.account))
      link(alice, event)
      row = -> { api(alice, :get, '/freethedream/projects').find { |p| p['id'] == doof['id'] } }
      expect(row.call['image_url']).to be_present
      expect(row.call['cover']).to be_nil
      # An event with no post is seen only by its maker, so not its picture.
      expect(api(bob, :get, '/freethedream/projects').find { |p| p['id'] == doof['id'] }['image_url']).to be_nil

      media = Fabricate(:media_attachment, account: alice.account)
      api(alice, :put, "/freethedream/projects/#{doof['id']}", project: { cover_media_attachment_id: media.id })
      expect(row.call).to include('cover' => include('id' => media.id.to_s), 'image_url' => row.call['cover']['preview_url'])
    end

    it "refuses someone else's upload" do
      media = Fabricate(:media_attachment, account: bob.account)
      api(alice, :put, "/freethedream/projects/#{doof['id']}", project: { cover_media_attachment_id: media.id })
      expect(response).to have_http_status(403)
    end
  end

  describe "who's in it" do
    before do
      api(bob, :post, "/freethedream/projects/#{doof['id']}/join")
      api(cara, :post, "/freethedream/projects/#{doof['id']}/join")
      kitchen = api(bob, :post, '/freethedream/projects', project: { title: 'Kitchen', parent_id: doof['id'] })
      fire = api(bob, :post, '/freethedream/items', item: { project_id: kitchen['id'], kind: 'job', title: 'build the fire', quantity: 2 })
      api(bob, :post, "/freethedream/items/#{fire['id']}/claim")
      api(cara, :post, "/freethedream/items/#{fire['id']}/claim")
    end

    it 'says what each person is on, whoever did something last first', :aggregate_failures do
      body = api(cara, :get, "/freethedream/projects/#{doof['id']}")
      people = body['people'].map { |row| [row['account']['id'], row['organiser'], row['jobs']] }
      expect(people).to eq [
        [cara.account.id.to_s, false, 1],
        [bob.account.id.to_s, false, 1],
        [alice.account.id.to_s, true, 0],
      ]
      expect(body['people'].pluck('last_active')).to all(be_present)
      expect(body['sections'].first).to include('title' => 'Kitchen', 'description' => '', 'people_count' => 2)
    end

    it 'counts saying something as being active' do
      api(alice, :post, '/freethedream/comments', subject_type: 'project', subject_id: doof['id'], body: 'Who has a trailer?')
      body = api(cara, :get, "/freethedream/projects/#{doof['id']}")
      expect(body['people'].first['account']['id']).to eq alice.account.id.to_s
    end
  end

  describe 'the activity' do
    it 'lists the latest updates on their own, newest first' do
      api(bob, :post, "/freethedream/projects/#{doof['id']}/join")
      api(bob, :post, '/freethedream/projects', project: { title: 'Ceremony', parent_id: doof['id'] })
      body = api(bob, :get, "/freethedream/projects/#{doof['id']}/activity")
      expect(body.first).to include('verb' => 'section_added', 'data' => include('title' => 'Ceremony'))
    end
  end

  describe 'the dashboard' do
    let(:kitchen) { api(bob, :post, '/freethedream/projects', project: { title: 'Kitchen', parent_id: doof['id'] }) }
    let(:sound) { api(alice, :post, '/freethedream/projects', project: { title: 'Sound', parent_id: doof['id'] }) }

    # Join first: only someone in the emergence can coalesce a gang.
    before do
      api(bob, :post, "/freethedream/projects/#{doof['id']}/join")
      api(cara, :post, "/freethedream/projects/#{doof['id']}/join")
      kitchen
      sound
    end

    def mine(user)
      api(user, :get, "/freethedream/projects/#{doof['id']}")['mine']
    end

    it "gathers the viewer's groups, jobs, and what they're bringing", :aggregate_failures do
      plates = api(bob, :post, '/freethedream/items', item: { project_id: kitchen['id'], kind: 'need', title: 'plates', quantity: 30 })
      api(bob, :post, '/freethedream/items', item: { project_id: kitchen['id'], kind: 'need', title: 'tea towels' })
      fire = api(bob, :post, '/freethedream/items', item: { project_id: kitchen['id'], kind: 'job', title: 'build the fire', quantity: 2 })
      api(alice, :post, '/freethedream/items', item: { project_id: sound['id'], kind: 'need', title: 'speakers', quantity: 2 })
      api(cara, :post, "/freethedream/items/#{fire['id']}/claim")
      api(cara, :post, "/freethedream/items/#{plates['id']}/bring", quantity: 10)

      body = mine(cara)
      expect(body['groups'].pluck('title')).to eq ['Kitchen']
      expect(body['jobs']).to eq [{ 'id' => fire['id'], 'slug' => 'build-the-fire', 'title' => 'build the fire', 'section' => { 'id' => kitchen['id'], 'slug' => 'kitchen', 'title' => 'Kitchen' } }]
      expect(body['bringing']).to eq [{ 'id' => plates['id'], 'title' => 'plates', 'quantity' => 10, 'unit' => '', 'about' => 30, 'more_welcome' => false, 'section' => { 'id' => kitchen['id'], 'slug' => 'kitchen', 'title' => 'Kitchen' } }]
      # Ten of about thirty plates isn't sorted yet; tea towels (one) are
      # sorted by anyone bringing one.
      expect(body['needed'].pluck('title')).to eq ['plates', 'tea towels']
      expect(body['needed_count']).to eq 2

      api(bob, :post, "/freethedream/items/#{plates['id']}/bring", quantity: 20)
      expect(mine(cara)['needed'].pluck('title')).to eq ['tea towels']
    end

    it 'counts talk from others until you look', :aggregate_failures do
      api(bob, :post, '/freethedream/comments', subject_type: 'project', subject_id: kitchen['id'], body: 'Who has a big pot?')

      expect(mine(cara)['unseen']).to eq [{ 'id' => kitchen['id'], 'title' => 'Kitchen', 'count' => 1 }]
      expect(mine(bob)['unseen']).to eq []
      expect(mine(bob)['groups'].first).to include('title' => 'Kitchen', 'unseen' => 0)

      api(cara, :post, "/freethedream/projects/#{kitchen['id']}/seen")
      expect(mine(cara)['unseen']).to eq []
    end

    it 'is not there for someone outside the project' do
      expect(mine(Fabricate(:user))).to be_nil
    end
  end
end
