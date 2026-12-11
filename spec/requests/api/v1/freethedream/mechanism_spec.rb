# frozen_string_literal: true

require 'rails_helper'

# FreeTheDream's mechanism, walked through a mini doof
# (docs/spaces/freethedream.md, "The mechanism").
RSpec.describe 'API V1 FreeTheDream mechanism' do
  let(:alice) { Fabricate(:user) }
  let(:bob)   { Fabricate(:user) }
  let(:cara)  { Fabricate(:user) }

  def headers_for(user)
    token = Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: 'read:statuses write:statuses')
    { 'Authorization' => "Bearer #{token.token}" }
  end

  def api(user, verb, path, params = {})
    public_send(verb, "/api/v1/freethedream#{path}", params: params, headers: headers_for(user), as: :json)
    response.parsed_body
  end

  # A projekt lives in a Krew: one of the user's own, open to join unless
  # it is `by_request` (an ask-to-join Krew).
  def start_project(user, joining: 'open', krew: nil, **attrs)
    krew ||= Fabricate(:krew, seeded_by: user.account, access: joining == 'by_request' ? 'approval' : 'open')
    api(user, :post, '/projects', project: { title: 'Mini Doof', krew_id: krew.id }.merge(attrs))
  end

  # Being in a projekt is being in its Krew, so that is what you leave.
  def leave_krew(user, project)
    Freethedream::Project.find(project['id']).krew.leave!(user.account)
  end

  it 'refuses signed-out requests' do
    get '/api/v1/freethedream/projects'
    expect(response).to have_http_status(401)
  end

  describe 'projects and parts' do
    it 'starts a project run by its creator, who is its first member', :aggregate_failures do
      body = start_project(alice)

      expect(response).to have_http_status(201)
      expect(body['owner']['id']).to eq alice.account_id.to_s
      expect(body['membership']).to eq 'member'
      expect(body['can']).to include('add' => true, 'edit' => true)
      expect(api(bob, :get, '/projects').pluck('title')).to include('Mini Doof')
    end

    it 'lets anyone who has joined add a part, owned by them', :aggregate_failures do
      doof = start_project(alice)

      api(bob, :post, '/projects', project: { title: 'Live Stage', parent_id: doof['id'] })
      expect(response).to have_http_status(403)

      api(bob, :post, "/projects/#{doof['id']}/join")
      stage = api(bob, :post, '/projects', project: { title: 'Live Stage', parent_id: doof['id'] })
      expect(response).to have_http_status(201)
      expect(stage['owner']['id']).to eq bob.account_id.to_s
      expect(stage['ancestors'].pluck('title')).to eq ['Mini Doof']

      # A gang holds fractals, and a fractal holds nothing.
      lighting = api(bob, :post, '/projects', project: { title: 'Lighting', parent_id: stage['id'] })
      expect(lighting).to include('level' => 'fractal')
      expect(lighting['ancestors'].pluck('title')).to eq ['Mini Doof', 'Live Stage']

      api(bob, :post, '/projects', project: { title: 'Spots', parent_id: lighting['id'] })
      expect(response).to have_http_status(422)
    end

    # A Komponent is anyone's in the projekt to change (Kommons "Editable
    # names of Komponents", 2026-12-11); someone outside it can't.
    it 'lets anyone in the projekt change a Komponent', :aggregate_failures do
      doof = start_project(alice)
      api(bob, :post, "/projects/#{doof['id']}/join")
      stage = api(bob, :post, '/projects', project: { title: 'Live Stage', parent_id: doof['id'] })

      api(cara, :put, "/projects/#{stage['id']}", project: { title: 'Mine now' })
      expect(response).to have_http_status(403)

      api(alice, :put, "/projects/#{stage['id']}", project: { title: 'Main Stage' })
      expect(response).to have_http_status(200)

      body = api(bob, :put, "/projects/#{stage['id']}", project: { done: true })
      expect(body['done']).to be true
    end

    it "refuses to remove a project holding someone else's work", :aggregate_failures do
      doof = start_project(alice)
      api(bob, :post, "/projects/#{doof['id']}/join")
      api(bob, :post, '/projects', project: { title: 'Live Stage', parent_id: doof['id'] })

      expect(api(alice, :get, "/projects/#{doof['id']}")).to include('can' => include('remove' => false), 'others_inside' => true)
      expect(api(bob, :get, "/projects/#{doof['id']}")['others_inside']).to be false
      api(alice, :delete, "/projects/#{doof['id']}")
      expect(response).to have_http_status(403)
    end

    it 'removes a part with everything only it held', :aggregate_failures do
      doof = start_project(alice)
      kitchen = api(alice, :post, '/projects', project: { title: 'Kitchen', parent_id: doof['id'] })
      need = api(alice, :post, '/items', item: { project_id: kitchen['id'], kind: 'need', title: 'Pots' })

      api(alice, :delete, "/projects/#{kitchen['id']}")
      expect(response).to have_http_status(200)
      expect(Freethedream::Item.exists?(need['id'])).to be false
    end

    it 'takes the links of the gangs and fractals inside with it', :aggregate_failures do
      doof = start_project(alice)
      kitchen = api(alice, :post, '/projects', project: { title: 'Kitchen', parent_id: doof['id'] })
      cooking = api(alice, :post, '/projects', project: { title: 'Cooking', parent_id: kitchen['id'] })
      event = Event.create!(account: alice.account, title: 'Cook-up', start_time: 3.days.from_now, end_time: 4.days.from_now)
      links = [kitchen, cooking].map do |part|
        KornerAttachment.create!(source_slug: 'kalendar', source_id: event.id, target_slug: 'freethedream', target_id: part['id'].to_i,
                                 kind: KornerAttachment::KIND_LINK, created_by_account: alice.account)
      end

      api(alice, :delete, "/projects/#{doof['id']}")
      expect(response).to have_http_status(200)
      expect(Freethedream::Project.where(id: [doof, kitchen, cooking].pluck('id'))).to be_empty
      expect(KornerAttachment.where(id: links.map(&:id))).to be_empty
      expect(Event.exists?(event.id)).to be true
    end
  end

  describe 'joining' do
    it 'joins an open project in one tap' do
      doof = start_project(alice)
      expect(api(bob, :post, "/projects/#{doof['id']}/join")['membership']).to eq 'member'
    end

    it 'asks to join a by-request project, and anyone in can let them in', :aggregate_failures do
      house = start_project(alice, title: 'Communal house', joining: 'by_request')
      api(alice, :post, "/projects/#{house['id']}/requests/#{bob.account_id}/accept")
      expect(response).to have_http_status(404)

      expect(api(cara, :post, "/projects/#{house['id']}/join")['membership']).to eq 'requested'
      api(alice, :post, "/projects/#{house['id']}/requests/#{cara.account_id}/accept")

      expect(api(bob, :post, "/projects/#{house['id']}/join")['membership']).to eq 'requested'
      expect(api(cara, :get, "/projects/#{house['id']}")['requests'].pluck('id')).to eq [bob.account_id.to_s]

      api(Fabricate(:user), :post, "/projects/#{house['id']}/requests/#{bob.account_id}/accept")
      expect(response).to have_http_status(403)

      api(cara, :post, "/projects/#{house['id']}/requests/#{bob.account_id}/accept")
      expect(api(bob, :get, "/projects/#{house['id']}")['membership']).to eq 'member'
    end

    it 'leaves what you made up for grabs when you leave, and anyone in can take it over', :aggregate_failures do
      doof = start_project(alice)
      api(bob, :post, "/projects/#{doof['id']}/join")
      api(cara, :post, "/projects/#{doof['id']}/join")
      stage = api(bob, :post, '/projects', project: { title: 'Live Stage', parent_id: doof['id'] })

      leave_krew(bob, doof)
      body = api(cara, :get, "/projects/#{stage['id']}")
      expect(body['up_for_grabs']).to be true
      expect(body['can']['take_over']).to be true

      expect(api(cara, :post, "/projects/#{stage['id']}/take_over")['owner']['id']).to eq cara.account_id.to_s
    end

    it 'hands a part to another member', :aggregate_failures do
      doof = start_project(alice)
      api(bob, :post, "/projects/#{doof['id']}/join")
      kitchen = api(alice, :post, '/projects', project: { title: 'Kitchen', parent_id: doof['id'] })

      api(alice, :post, "/projects/#{kitchen['id']}/hand_over", account_id: cara.account_id)
      expect(response).to have_http_status(403)

      body = api(alice, :post, "/projects/#{kitchen['id']}/hand_over", account_id: bob.account_id)
      expect(body['owner']['id']).to eq bob.account_id.to_s
    end
  end

  describe 'items' do
    let!(:doof) { start_project(alice) }

    before do
      api(bob, :post, "/projects/#{doof['id']}/join")
      api(cara, :post, "/projects/#{doof['id']}/join")
    end

    it 'counts offers against a need straight away, and shows spares', :aggregate_failures do
      need = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'need', title: 'Generator', category: 'things', quantity: 1 })

      api(bob, :post, '/items', item: { need_id: need['id'], title: 'My generator', quantity: 1 })
      api(cara, :post, '/items', item: { need_id: need['id'], title: 'Spare generator', quantity: 1 })

      body = api(alice, :get, "/items/#{need['id']}")
      expect(body).to include('covered' => 2, 'spare' => 1)
      expect(body['offers'].pluck('kind')).to all(eq 'offer')
    end

    it 'treats money as just another need', :aggregate_failures do
      need = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'need', title: 'Permits', category: 'money', quantity: 400 })
      api(bob, :post, '/items', item: { need_id: need['id'], title: 'Towards permits', quantity: 150 })

      expect(api(alice, :get, "/items/#{need['id']}")).to include('covered' => 150, 'spare' => 0)
    end

    # The checklist (Tal, 2026-11-10): adding a To do doesn't put you on
    # it; anyone can say they're on it, and anyone can tick it off.
    it 'adds a To do with nobody on it, and anyone can get on it and tick it off', :aggregate_failures do
      fire = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'job', title: 'Fire twirler' })
      expect(fire).to include('claimed' => 0, 'claimed_by_me' => false, 'done' => false)

      api(alice, :post, "/items/#{fire['id']}/claim")
      api(bob, :post, "/items/#{fire['id']}/claim")
      expect(api(cara, :post, "/items/#{fire['id']}/claim")['claimed']).to eq 3

      api(alice, :post, "/items/#{fire['id']}/unclaim")
      expect(api(bob, :get, "/items/#{fire['id']}")['claimers'].pluck('id')).to eq [bob.account_id.to_s, cara.account_id.to_s]

      expect(api(cara, :post, "/items/#{fire['id']}/done")['done']).to be true
      expect(api(bob, :post, "/items/#{fire['id']}/undone")['done']).to be false
    end

    # Pay and Book are To dos of their own kind (decisions.md, 2026-11-11).
    it 'adds a Pay with its amount and a Book, ticked off like any To do', :aggregate_failures do
      hall = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'job', task: 'pay', title: 'Hall deposit', quantity: 200, unit: '$' })
      expect(hall).to include('task' => 'pay', 'quantity' => 200, 'unit' => '$', 'done' => false)
      expect(api(bob, :post, "/items/#{hall['id']}/claim")['claimed']).to eq 1
      expect(api(bob, :post, "/items/#{hall['id']}/done")['done']).to be true

      bus = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'job', task: 'book', title: 'The bus' })
      expect(bus['task']).to eq 'book'
      expect(api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'job', title: 'Sweep' })['task']).to eq 'todo'
    end

    # A Decide is a quick Kuestion in the Komponent (decisions.md, 2026-11-11).
    it 'adds a Decide that asks a Kuestion, picked on the entry and ticked once decided', :aggregate_failures do
      day = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'job', task: 'decide', title: 'Which day?', options: %w(Sat Sun) })
      expect(day['decide']).to include('options' => [{ 'label' => 'Sat', 'count' => 0 }, { 'label' => 'Sun', 'count' => 0 }], 'mine' => nil)
      question = Question.find(day['decide']['kuestion_id'])
      expect(question).to have_attributes(title: 'Which day?', answer_format: 'mc', freethedream_project_id: doof['id'].to_i)

      post "/api/v2/kuestions/#{question.id}/answers", params: { choice_index: 1 }, headers: headers_for(bob), as: :json
      expect(response).to have_http_status(201)
      seen = api(bob, :get, "/items/#{day['id']}")['decide']
      expect(seen).to include('mine' => 1)
      expect(seen['options'].pluck('count')).to eq [0, 1]
      expect(api(cara, :post, "/items/#{day['id']}/done")['done']).to be true

      api(alice, :delete, "/items/#{day['id']}")
      expect(Question.exists?(question.id)).to be false
    end

    it 'asks a Decide as Yes or No without choices, and wants two to four', :aggregate_failures do
      rain = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'job', task: 'decide', title: 'Go ahead if it rains?' })
      expect(rain['decide']['options'].pluck('label')).to eq %w(Yes No)

      api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'job', task: 'decide', title: 'Colour?', options: %w(A B C D E) })
      expect(response).to have_http_status(422)
      expect(Freethedream::Item.where(title: 'Colour?')).to be_empty
    end

    it 'gives only a To do a kind of its own', :aggregate_failures do
      api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'need', task: 'pay', title: 'Gas' })
      expect(response).to have_http_status(422)
      api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'job', task: 'nonsense', title: 'Sweep' })
      expect(response).to have_http_status(422)
    end

    # Kommons "Checklist" (2026-11-18): tap an entry's kind to change it.
    describe 'changing what kind of entry it is' do
      def retype(user, item, **to)
        api(user, :put, "/items/#{item['id']}", item: to)
      end

      it 'moves between the kinds of To do, keeping who is on it and a tick', :aggregate_failures do
        sweep = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'job', title: 'Hall deposit' })
        api(bob, :post, "/items/#{sweep['id']}/claim")
        api(bob, :post, "/items/#{sweep['id']}/done")

        paid = retype(alice, sweep, task: 'pay')
        expect(response).to have_http_status(200)
        expect(paid).to include('kind' => 'job', 'task' => 'pay', 'done' => true, 'claimed' => 1, 'title' => 'Hall deposit')
        expect(retype(alice, paid, task: 'book')['task']).to eq 'book'
      end

      it 'keeps a Pay amount as a Bring of that much, and drops it for a plain To do', :aggregate_failures do
        hall = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'job', task: 'pay', title: 'Hall', quantity: 200, unit: '$' })
        api(bob, :post, "/items/#{hall['id']}/claim")

        bring = retype(alice, hall, kind: 'need')
        expect(bring).to include('kind' => 'need', 'quantity' => 200, 'unit' => '$', 'left' => 200)
        expect(Freethedream::Claim.where(item_id: bring['id'])).to be_empty

        todo = retype(alice, bring, kind: 'job', task: 'todo')
        expect(todo).to include('kind' => 'job', 'task' => 'todo', 'quantity' => 1, 'unit' => '')
      end

      it 'asks a Yes or No Kuestion for a new Decide, and takes it away again', :aggregate_failures do
        day = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'job', title: 'Go ahead if it rains?' })
        api(alice, :post, "/items/#{day['id']}/done")

        decide = retype(alice, day, task: 'decide')
        expect(decide).to include('task' => 'decide', 'done' => false)
        expect(decide['decide']['options'].pluck('label')).to eq %w(Yes No)
        question = Question.find(decide['decide']['kuestion_id'])
        expect(question.freethedream_project_id).to eq doof['id'].to_i

        expect(retype(alice, decide, task: 'todo')['decide']).to be_nil
        expect(Question.exists?(question.id)).to be false
      end

      it 'leaves something people are bringing as something to bring', :aggregate_failures do
        gas = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'need', title: 'Gas' })
        api(bob, :post, "/items/#{gas['id']}/bring", quantity: 1)

        retype(alice, gas, kind: 'job')
        expect(response).to have_http_status(422)
        expect(response.parsed_body['error']).to eq 'People are bringing it, so it stays something to bring'
        expect(Freethedream::Item.find(gas['id']).kind).to eq 'need'
      end

      it 'is only for whoever added it, and only between checklist kinds', :aggregate_failures do
        sweep = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'job', title: 'Sweep' })
        retype(bob, sweep, task: 'pay')
        expect(response).to have_http_status(403)

        retype(alice, sweep, kind: 'offer')
        expect(response).to have_http_status(422)
        retype(alice, sweep, task: 'nonsense')
        expect(response).to have_http_status(422)
        expect(Freethedream::Item.find(sweep['id'])).to have_attributes(kind: 'job', task: 'todo')
      end
    end

    it 'ticks off only a To do, and only for people in the projekt', :aggregate_failures do
      gas = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'need', title: 'Gas' })
      api(alice, :post, "/items/#{gas['id']}/done")
      expect(response).to have_http_status(403)

      fire = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'job', title: 'Fire twirler' })
      api(Fabricate(:user), :post, "/items/#{fire['id']}/done")
      expect(response).to have_http_status(403)
    end

    it "keeps a projekt's kind on the projekt, and shows it on its Komponents", :aggregate_failures do
      expect(api(alice, :put, "/projects/#{doof['id']}", project: { kind: 'gathering' })['kind']).to eq 'gathering'
      kitchen = api(alice, :post, '/projects', project: { title: 'Kitchen', parent_id: doof['id'], kind: 'campaign' })
      expect(kitchen['kind']).to eq 'gathering'
      api(alice, :put, "/projects/#{doof['id']}", project: { kind: 'nonsense' })
      expect(response).to have_http_status(422)
    end

    it 'adds no new ideas: an idea goes into Actualise' do
      api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'idea', title: 'Fire twirler' })
      expect(response).to have_http_status(422)
    end

    it 'shows one item in several parts', :aggregate_failures do
      stage = api(alice, :post, '/projects', project: { title: 'Live Stage', parent_id: doof['id'] })
      kitchen = api(alice, :post, '/projects', project: { title: 'Kitchen', parent_id: doof['id'] })
      need = api(alice, :post, '/items', item: { project_id: stage['id'], kind: 'need', title: 'Generator' })

      api(bob, :post, "/items/#{need['id']}/placements", project_id: kitchen['id'])
      expect(api(alice, :get, "/projects/#{kitchen['id']}")['items'].pluck('id')).to include(need['id'])
    end

    it 'links parts as dependencies, but not in a loop', :aggregate_failures do
      stage = api(alice, :post, '/projects', project: { title: 'Live Stage', parent_id: doof['id'] })
      power = api(alice, :post, '/projects', project: { title: 'Power', parent_id: doof['id'] })

      body = api(bob, :post, "/projects/#{stage['id']}/dependencies", depends_on_id: power['id'])
      expect(body['depends_on'].pluck('title')).to eq ['Power']
      expect(api(bob, :get, "/projects/#{power['id']}")['needed_by'].pluck('title')).to eq ['Live Stage']

      api(bob, :post, "/projects/#{power['id']}/dependencies", depends_on_id: stage['id'])
      expect(response).to have_http_status(422)
    end

    # Kommons "Tagging people on a checklist item" (2026-11-22).
    it 'suggests someone in the projekt for an entry, tells them, and ends when they take it on', :aggregate_failures do
      job = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'job', title: 'Run the generator' })

      body = api(cara, :post, "/items/#{job['id']}/suggest", account_id: bob.account_id)
      expect(body['suggested'].pluck('id')).to eq [bob.account_id.to_s]
      expect(api(bob, :get, "/items/#{job['id']}")['suggested_me']).to be true
      suggested = Nudges::Event.where(source_korner_slug: 'freethedream', verb: 'item_suggested')
      expect(suggested.pluck(:actor_account_id, :recipient_account_id, :source_id)).to eq [[cara.account_id, bob.account_id, job['id'].to_i]]

      # Suggesting them again changes nothing, and tells them nothing more.
      api(alice, :post, "/items/#{job['id']}/suggest", account_id: bob.account_id)
      expect(suggested.count).to eq 1

      api(bob, :post, "/items/#{job['id']}/claim")
      expect(api(alice, :get, "/items/#{job['id']}")['suggested']).to eq []
    end

    it 'lets whoever was suggested say it is not for them, and suggests only people in the projekt', :aggregate_failures do
      need = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'need', title: 'Generator', quantity: 1 })
      api(alice, :post, "/items/#{need['id']}/suggest", account_id: cara.account_id)

      api(cara, :post, "/items/#{need['id']}/unsuggest")
      expect(api(alice, :get, "/items/#{need['id']}")['suggested']).to eq []

      api(alice, :post, "/items/#{need['id']}/suggest", account_id: Fabricate(:user).account_id)
      expect(response).to have_http_status(422)

      api(Fabricate(:user), :post, "/items/#{need['id']}/suggest", account_id: bob.account_id)
      expect(response).to have_http_status(403)
    end

    it 'lets only the owner change an item, and members comment', :aggregate_failures do
      need = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'need', title: 'PA system' })

      api(bob, :put, "/items/#{need['id']}", item: { title: 'Big PA' })
      expect(response).to have_http_status(403)

      api(bob, :post, '/comments', subject_type: 'item', subject_id: need['id'], body: 'I know someone with one')
      expect(api(alice, :get, "/items/#{need['id']}")['comments'].pluck('body')).to eq ['I know someone with one']

      outsider = Fabricate(:user)
      api(outsider, :post, '/comments', subject_type: 'item', subject_id: need['id'], body: 'hi')
      expect(response).to have_http_status(403)
    end
  end

  describe 'Mycelium' do
    def grow(user, title, category: 'things', quantity: 1)
      api(user, :post, '/mycelium', mycelium_item: { category: category, title: title, quantity: quantity })
    end

    it 'keeps your Mycelium private, and sharing it into an emergence you are in offers it there', :aggregate_failures do
      doof = start_project(alice)
      generator = grow(bob, 'Generator')
      expect(api(alice, :get, '/mycelium')).to be_empty

      api(bob, :post, "/mycelium/#{generator['id']}/offer", project_id: doof['id'])
      expect(response).to have_http_status(403)

      api(bob, :post, "/projects/#{doof['id']}/join")
      shared = api(bob, :post, "/mycelium/#{generator['id']}/offer", project_id: doof['id'], quantity: 1)
      expect(shared['offered_in'].map { |o| o['project']['title'] }).to eq ['Mini Doof']

      offers = Freethedream::Item.offer_kind.where(root_id: doof['id'].to_i, need_id: nil)
      expect(offers.pluck(:title, :mycelium_item_id)).to eq [['Generator', generator['id'].to_i]]

      api(bob, :post, "/mycelium/#{generator['id']}/withdraw", project_id: doof['id'])
      expect(offers.reload).to be_empty
    end

    it 'suggests what a shared thing could cover, and lists yours on a need', :aggregate_failures do
      doof = start_project(alice)
      api(bob, :post, "/projects/#{doof['id']}/join")
      need = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'need', title: '2 generators', category: 'things' })
      api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'need', title: 'Gazebo', category: 'space' })
      generator = grow(bob, 'Generator')
      grow(bob, 'Guitar lessons', category: 'skills')

      suggested = api(bob, :get, "/mycelium/#{generator['id']}/suggestions", project_id: doof['id'])
      expect(suggested.pluck('title')).to eq ['2 generators']

      expect(api(bob, :get, '/mycelium', for_item: need['id']).pluck('title')).to eq ['Generator']
    end

    it 'brings a need from your Mycelium as one offer, linked back', :aggregate_failures do
      doof = start_project(alice)
      api(bob, :post, "/projects/#{doof['id']}/join")
      need = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'need', title: 'Generator', category: 'things' })
      generator = grow(bob, 'Generator')

      api(bob, :post, "/items/#{need['id']}/bring", quantity: 1, mycelium_item_id: generator['id'])

      expect(api(bob, :get, '/mycelium').first['bringing'].map { |b| b['need']['title'] }).to eq ['Generator']
      expect(api(alice, :get, "/items/#{need['id']}")['covered']).to eq 1
    end

    it 'nudges whoever shared something a new need could use, and nobody else', :aggregate_failures do
      doof = start_project(alice)
      [bob, cara].each { |user| api(user, :post, "/projects/#{doof['id']}/join") }
      api(bob, :post, "/mycelium/#{grow(bob, 'Generator')['id']}/offer", project_id: doof['id'])
      api(cara, :post, "/mycelium/#{grow(cara, 'Bunting')['id']}/offer", project_id: doof['id'])

      need = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'need', title: 'Spare generator', category: 'things' })

      matched = Nudges::Event.where(source_korner_slug: 'freethedream', verb: 'mycelium_matched')
      expect(matched.pluck(:recipient_account_id, :source_id)).to eq [[bob.account_id, need['id'].to_i]]
    end

    it 'puts a one-off offer into your Mycelium' do
      doof = start_project(alice)
      api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'offer', title: 'Trestle tables', quantity: 4 })

      expect(api(alice, :get, '/mycelium').pluck('title', 'quantity')).to eq [['Trestle tables', 4]]
    end

    it 'takes you off what you were actualising when you leave' do
      doof = start_project(alice)
      api(bob, :post, "/projects/#{doof['id']}/join")
      job = api(alice, :post, '/items', item: { project_id: doof['id'], kind: 'job', title: 'Sound tech' })
      api(alice, :post, "/items/#{job['id']}/claim")
      api(bob, :post, "/items/#{job['id']}/claim")

      leave_krew(bob, doof)
      expect(api(alice, :get, "/items/#{job['id']}")['claimers'].pluck('id')).to eq [alice.account_id.to_s]
    end

    it 'takes what you shared from your Mycelium out when you leave' do
      doof = start_project(alice)
      api(bob, :post, "/projects/#{doof['id']}/join")
      van = grow(bob, 'Van')
      api(bob, :post, "/mycelium/#{van['id']}/offer", project_id: doof['id'])

      leave_krew(bob, doof)
      expect(api(bob, :get, '/mycelium').first['offered_in']).to be_empty
    end
  end

  describe 'the Krew' do
    def krew_of(project)
      Freethedream::Project.find(project['id']).krew
    end

    it "lists one Krew's projekts for its page, hidden ones only to its members", :aggregate_failures do
      krew = Fabricate(:krew, seeded_by: alice.account)
      start_project(alice, krew: krew, title: 'Mini Doof')
      start_project(alice, krew: krew, title: 'First album')
      start_project(alice, title: 'Elsewhere')
      hidden = Fabricate(:krew, seeded_by: alice.account, access: 'invite_only')
      start_project(alice, krew: hidden, title: 'Secret doof')

      expect(api(bob, :get, '/projects', krew_id: krew.id).pluck('title')).to contain_exactly('Mini Doof', 'First album')
      expect(api(bob, :get, '/projects', krew_id: krew.id).pluck('krew_slug').uniq).to eq [krew.slug]
      expect(api(bob, :get, '/projects', krew_id: hidden.id)).to eq []
      expect(api(alice, :get, '/projects', krew_id: hidden.id).pluck('title')).to eq ['Secret doof']
    end

    it 'keeps one list of requests, whether asked on the emergence or its Krew', :aggregate_failures do
      house = start_project(alice, title: 'Communal house', joining: 'by_request')
      krew = krew_of(house)

      api(bob, :post, "/projects/#{house['id']}/join")
      expect(krew.krew_join_requests.pluck(:account_id)).to eq [bob.account_id]

      krew.krew_join_requests.create!(account: cara.account)
      expect(api(cara, :get, "/projects/#{house['id']}")['membership']).to eq 'requested'
      expect(api(alice, :get, "/projects/#{house['id']}")['requests'].pluck('id')).to eq [bob.account_id.to_s, cara.account_id.to_s]

      api(cara, :post, "/projects/#{house['id']}/leave")
      expect(krew.krew_join_requests.pluck(:account_id)).to eq [bob.account_id]
    end

    it 'lives in the Krew it was started in, Konnected to it', :aggregate_failures do
      krew = Fabricate(:krew, seeded_by: alice.account)
      krew.krew_memberships.create!(account: bob.account, role: 'member', source: 'direct')
      doof = start_project(alice, krew: krew)

      expect(krew_of(doof)).to eq krew
      expect(Freethedream::Project.find(doof['id']).memberships.member.pluck(:account_id)).to contain_exactly(alice.account_id, bob.account_id)
      expect(doof['krew']).to include('id' => krew.id.to_s, 'slug' => krew.slug, 'access' => 'open')
      expect(Kronk::AttachmentEffects.between('freethedream', doof['id'].to_i, 'krew', krew.id)).to exist
    end

    it 'needs one of your own Krews to start one in', :aggregate_failures do
      api(alice, :post, '/projects', project: { title: 'Mini Doof' })
      expect(response).to have_http_status(422)

      api(alice, :post, '/projects', project: { title: 'Mini Doof', krew_id: Fabricate(:krew).id })
      expect(response).to have_http_status(422)
    end

    it 'holds several projekts in one Krew, with the same people', :aggregate_failures do
      krew = Fabricate(:krew, seeded_by: alice.account)
      doof = start_project(alice, krew: krew)
      house = start_project(alice, krew: krew, title: 'Communal house')

      api(bob, :post, "/projects/#{doof['id']}/join")
      expect(api(bob, :get, "/projects/#{house['id']}")['membership']).to eq 'member'
      expect(krew.reload.freethedream_projects.pluck(:title)).to contain_exactly('Mini Doof', 'Communal house')
    end

    it 'joins the Krew from the emergence, and leaves it only from the Krew', :aggregate_failures do
      doof = start_project(alice)
      api(bob, :post, "/projects/#{doof['id']}/join")
      expect(krew_of(doof).members).to contain_exactly(alice.account, bob.account)

      api(bob, :post, "/projects/#{doof['id']}/leave")
      expect(response).to have_http_status(403)

      leave_krew(bob, doof)
      expect(api(bob, :get, "/projects/#{doof['id']}")['membership']).to eq 'none'
    end

    it 'keeps an emergence in an invite-only Krew to its members', :aggregate_failures do
      hidden = start_project(alice, krew: Fabricate(:krew, seeded_by: alice.account, access: 'invite_only'), title: 'Secret garden')
      shown = start_project(alice)

      api(bob, :get, "/projects/#{hidden['id']}")
      expect(response).to have_http_status(404)
      api(bob, :post, "/projects/#{hidden['id']}/join")
      expect(response).to have_http_status(404)
      expect(api(bob, :get, '/projects').pluck('id')).to eq [shown['id']]
      expect(api(alice, :get, '/projects').pluck('id')).to contain_exactly(hidden['id'], shown['id'])
      expect(api(alice, :get, "/projects/#{hidden['id']}")['joining']).to eq 'krew'
    end

    it 'keeps an emergence Konnected to its own Krew' do
      doof = start_project(alice)
      link = Kronk::AttachmentEffects.between('freethedream', doof['id'].to_i, 'krew', krew_of(doof).id).first

      delete "/api/v1/attachments/#{link.id}", headers: headers_for(alice)
      expect(response).to have_http_status(422)
    end

    it 'joins and leaves the emergence with the Krew', :aggregate_failures do
      doof = start_project(alice)
      krew = krew_of(doof)

      krew.krew_memberships.create!(account: bob.account, role: 'member', source: 'direct')
      expect(api(bob, :get, "/projects/#{doof['id']}")['membership']).to eq 'member'

      krew.krew_memberships.find_by(account: bob.account).destroy!
      expect(api(bob, :get, "/projects/#{doof['id']}")['membership']).to eq 'none'
      expect(krew.reload.member_count).to eq 1
    end

    it 'asks to join the Krew when the emergence is by request, and accepting lets them into both', :aggregate_failures do
      house = start_project(alice, title: 'Communal house', joining: 'by_request')
      expect(krew_of(house).access).to eq 'approval'

      api(bob, :post, "/projects/#{house['id']}/join")
      expect(krew_of(house).members).to_not include(bob.account)

      api(alice, :post, "/projects/#{house['id']}/requests/#{bob.account_id}/accept")
      expect(krew_of(house).members).to include(bob.account)
    end

    it 'gives an emergence seeded before Krews its Krew, with everyone in it' do
      doof = start_project(alice)
      api(bob, :post, "/projects/#{doof['id']}/join")
      project = Freethedream::Project.find(doof['id'])
      old = project.krew
      project.update_column(:krew_id, nil)

      krew = project.reload.ensure_krew!
      expect(krew).to_not eq old
      expect(krew.members).to contain_exactly(alice.account, bob.account)
    end
  end
end
