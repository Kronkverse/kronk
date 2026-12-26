# frozen_string_literal: true

require 'rails_helper'

# docs/spaces/freethedream.md: Projekts live inside Krews (Tal,
# 2026-10-30). A projekt's pages sit under its Krew; the Hub lists every
# projekt you can see (Tal, 2026-12-09).
RSpec.describe 'Projekts', :js, :streaming do
  include ProfileStories

  let(:email)               { 'test@example.com' }
  let(:password)            { 'password' }
  let(:confirmed_at)        { Time.zone.now }
  let(:finished_onboarding) { true }

  before { as_a_logged_in_user }

  # Kommons "Projekts in Hub" (Tal, 2026-12-09): every projekt you can see,
  # and Mine, each opening under its Krew.
  it 'lists the projekts you can see, and yours', :aggregate_failures do
    krew = Fabricate(:krew, seeded_by: bob.account, name: 'Mayhem')
    Freethedream::Project.create!(title: 'Mini Doof', owner: bob.account, krew: krew)
    other = Fabricate(:krew, name: 'Elsewhere')
    Freethedream::Project.create!(title: 'Big Doof', owner: other.seeded_by, krew: other)

    visit '/hub/freethedream'
    expect(page).to have_css('.space-card', text: 'Big Doof')
    click_on 'Mini Doof'
    expect(page).to have_current_path(%r{\A/hub/freethedream/p/})

    visit '/hub/freethedream/mine'
    expect(page).to have_css('.space-card', text: 'Mini Doof')
    expect(page).to have_no_css('.space-card', text: 'Big Doof')
  end

  # Kommons "Projekts finished" (Tal, 2026-12-18): greyed out for now.
  it 'greys out projekts that are done or have ended', :aggregate_failures do
    krew = Fabricate(:krew, seeded_by: bob.account, name: 'Mayhem')
    Freethedream::Project.create!(title: 'Mini Doof', owner: bob.account, krew: krew)
    Freethedream::Project.create!(title: 'Old Doof', owner: bob.account, krew: krew, ends_on: 3.days.ago.to_date)
    Freethedream::Project.create!(title: 'Done Doof', owner: bob.account, krew: krew, done_at: 1.day.ago)

    visit '/hub/freethedream'
    expect(page).to have_css('.space-card--past', text: 'Old Doof')
    expect(page).to have_css('.space-card--past', text: 'Done Doof')
    expect(page).to have_css('.space-card', text: 'Mini Doof')
    expect(page).to have_no_css('.space-card--past', text: 'Mini Doof')
  end

  it 'sends its settings to your Krews' do
    visit '/hub/freethedream/settings'
    expect(page).to have_current_path('/hub/krew')
  end

  # docs/spaces/freethedream.md, The Krew (Tal, 2026-10-31): a projekt is
  # seeded from its Krew's page, so the composer has no Krew to pick, and
  # seeding is bare: a title, what it's about and a cover.
  it 'seeds a projekt only from a Krew, with just a title' do
    # Over Projekts' own list (Tal, 2026-12-12); the old address forwards.
    visit '/hub/krew/composer/projekt'
    expect(page).to have_current_path('/hub/freethedream/composer')

    within('.compose-shell') do
      click_on 'Gathering'
      fill_in placeholder: 'Title', with: 'Mini Doof'
      expect(page).to have_text('Seed it from the Krew page')
      expect(page).to have_no_select('Krew')
      expect(page).to have_no_text('When (optional)')
      expect(page).to have_no_text('Komponents to start with')
      expect(page).to have_no_text('What it needs')
      expect(page).to have_button('Seed', disabled: true)
    end
  end

  # docs/spaces/krew.md, Projekts: a Krew with no projekts has no section,
  # and its first is seeded from Konnect.
  it "starts a projekt from its Krew's page" do
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    krew = Fabricate(:krew, seeded_by: bob.account, name: 'Mayhem')

    visit "/hub/krew/#{krew.slug}"
    expect(page).to have_css('.konnected-squares')
    expect(page).to have_no_css('.krew-detail__projekts')
    within('.konnected-squares') { click_on 'Konnect' }
    within('.attachment-picker') do
      click_on 'Projekts'
      click_on 'Seed a projekt'
    end

    # What kind of projekt it is comes first (Tal, 2026-11-10).
    expect(page).to have_text('What kind of projekt is it?')
    click_on 'Gathering'
    expect(page).to have_no_select('Krew')
    fill_in placeholder: 'Title', with: 'Mini Doof'
    click_on 'Seed'

    expect(page).to have_current_path(%r{\A/hub/freethedream/p/})
    doof = Freethedream::Project.find_by(title: 'Mini Doof')
    expect(doof.krew).to eq krew
    expect(doof.kind).to eq 'gathering'
  end

  # docs/spaces/freethedream.md, Kinds: a projekt's kind suggests names for
  # its Komponents, to tap.
  it 'suggests Komponents from the projekt kind' do
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    doof = Freethedream::Project.create!(title: 'Mini Doof', owner: bob.account, kind: 'gathering')

    visit "/hub/freethedream/p/#{doof.slug}"
    click_on '+ Add a Komponent'
    within('.compose-shell') do
      click_on 'Kitchen'
      expect(page).to have_field(placeholder: 'Sound, Design, Paperwork', with: 'Kitchen')
      click_on 'Add'
    end
    expect(page).to have_css('.freethedream-wheel__spoke', text: 'Kitchen')
  end

  # Kommons, 2026-11-10 (Projekts and Krew work): a Komponent's page is its
  # checklist. A Do is marked finished and anyone can say they're on it;
  # something to Bring is Bring (Tal, 2026-11-26: just Do and Bring).
  it "finishes a Do on a Komponent's checklist", :aggregate_failures do
    visit_kitchen
    expect(page).to have_text('Nothing on it yet')
    within('.freethedream-checklist__add') do
      fill_in placeholder: 'Add something to do', with: 'Email the council'
      send_keys :enter
    end

    within('.freethedream-checklist__entry', text: 'Email the council') do
      click_on 'I’m on it'
      expect(page).to have_css(".people-row a[href='/@#{bob.account.username}']")
      check
    end
    expect(page).to have_css('.freethedream-checklist__entry--done', text: 'Email the council')
    expect(Freethedream::Item.find_by(title: 'Email the council')).to be_done
  end

  it 'offers only Do and Bring to add' do
    visit_kitchen
    within('.freethedream-checklist__add') { find('.freethedream-checklist__pick', text: 'Do').click }
    expect(page.document.all('.privacy-dropdown__option').map(&:text)).to eq %w(Do Bring)
  end

  # Pay, Book and Decide aren't added any more (Tal, 2026-11-26); one added
  # before keeps working.
  it "pays for something added before as a Pay on a Komponent's checklist", :aggregate_failures do
    visit_kitchen
    kitchen = Freethedream::Project.find_by(title: 'Kitchen')
    deposit = Freethedream::Item.create!(kind: 'job', task: 'pay', title: 'hall deposit', quantity: 200, unit: '$', category: 'money', owner: bob.account, root_id: kitchen.top_id)
    deposit.placements.create!(project: kitchen)
    visit current_path

    within('.freethedream-checklist__entry', text: 'hall deposit') do
      expect(page).to have_css('.freethedream-checklist__kind', text: 'Pay')
      expect(page).to have_css('.freethedream-checklist__amount', text: '$200')
      click_on 'I’ll pay it'
      check
    end
    expect(page).to have_text('$200 to pay, $200 of it paid')
    expect(Freethedream::Item.find_by(title: 'hall deposit')).to have_attributes(task: 'pay', quantity: 200, unit: '$', done?: true)
  end

  # Kommons "Checklist" (2026-11-18): tap an entry's kind to change it.
  it 'changes what kind of entry something is by tapping its kind', :aggregate_failures do
    visit_kitchen
    within('.freethedream-checklist__add') do
      fill_in placeholder: 'Add something to do', with: 'Hall deposit'
      send_keys :enter
    end

    within('.freethedream-checklist__entry', text: 'Hall deposit') do
      find('.freethedream-checklist__kind--change', text: 'Do').click
    end
    page.document.find('.privacy-dropdown__option', text: 'Bring').click

    within('.freethedream-checklist__entry', text: 'Hall deposit') do
      expect(page).to have_css('.freethedream-checklist__kind', text: 'Bring')
      expect(page).to have_css('button[aria-pressed]', text: 'Bring')
    end
    expect(Freethedream::Item.find_by(title: 'Hall deposit')).to be_need_kind
  end

  # Kommons "Checklist" (2026-11-22): take off an entry added by mistake.
  # One tap for your own; asked first once someone else has a hand in it.
  it 'deletes an entry from its ⋯ menu', :aggregate_failures do
    visit_kitchen
    within('.freethedream-checklist__add') do
      fill_in placeholder: 'Add something to do', with: 'Hall deposti'
      send_keys :enter
    end

    within('.freethedream-checklist__entry', text: 'Hall deposti') do
      click_on 'More for Hall deposti'
    end
    page.document.find('.privacy-dropdown__option', text: 'Delete').click
    expect(page).to have_no_css('.freethedream-checklist__entry', text: 'Hall deposti')
    expect(Freethedream::Item.where(title: 'Hall deposti')).to be_empty
  end

  it 'asks before taking off an entry someone else is on', :aggregate_failures do
    visit_kitchen
    kitchen = Freethedream::Project.find_by(title: 'Kitchen')
    gas = Freethedream::Item.create!(kind: 'job', title: 'Gas bottles', owner: bob.account, root_id: kitchen.top_id)
    gas.placements.create!(project: kitchen)
    gas.claims.create!(account: Fabricate(:account))
    visit current_path

    within('.freethedream-checklist__entry', text: 'Gas bottles') do
      click_on 'More for Gas bottles'
    end
    page.document.find('.privacy-dropdown__option', text: 'Delete').click
    expect(page).to have_text('Someone else already has a hand in it.')
    click_on 'Take it off'
    expect(page).to have_no_css('.freethedream-checklist__entry', text: 'Gas bottles')
    expect(Freethedream::Item.where(title: 'Gas bottles')).to be_empty
  end

  # Kommons "Tagging people on a checklist item" (2026-11-22): tag someone
  # from the entry's ⋯ menu (Suggest until Tal, 2026-11-26); they see it,
  # and can say not for me.
  it 'tags someone in an entry from its ⋯ menu', :aggregate_failures do
    visit_kitchen
    sam = Fabricate(:account, username: 'sam', display_name: 'Sam')
    Freethedream::Membership.create!(project: Freethedream::Project.find_by(title: 'Mini Doof'), account: sam, state: :member)
    visit current_path
    within('.freethedream-checklist__add') do
      fill_in placeholder: 'Add something to do', with: 'Generator'
      send_keys :enter
    end

    within('.freethedream-checklist__entry', text: 'Generator') do
      click_on 'More for Generator'
    end
    page.document.find('.privacy-dropdown__option', text: 'Tag someone…').click
    page.document.find('.privacy-dropdown__option', text: 'Sam').click

    within('.freethedream-checklist__entry', text: 'Generator') do
      expect(page).to have_text('Tagged')
      expect(page).to have_css(".people-row a[href='/@sam']")
    end
    item = Freethedream::Item.find_by(title: 'Generator')
    expect(item.suggestions.pluck(:account_id)).to eq [sam.id]
  end

  # Tal, 2026-11-26: "On creating a checklist item, there's an option to tag
  # someone in it".
  it 'tags someone while adding an entry', :aggregate_failures do
    visit_kitchen
    sam = Fabricate(:account, username: 'sam', display_name: 'Sam')
    Freethedream::Membership.create!(project: Freethedream::Project.find_by(title: 'Mini Doof'), account: sam, state: :member)
    visit current_path
    within('.freethedream-checklist__add') { click_on 'Tag someone in what you’re adding' }
    page.document.find('.privacy-dropdown__option', text: 'Sam').click
    within('.freethedream-checklist__add') do
      click_on 'Tag someone in what you’re adding'
      expect(page).to have_button('Tag someone in what you’re adding', text: 'Tag 1')
      fill_in placeholder: 'Add something to do', with: 'Generator'
      send_keys :enter
    end

    within('.freethedream-checklist__entry', text: 'Generator') do
      expect(page).to have_text('Tagged')
      expect(page).to have_css(".people-row a[href='/@sam']")
    end
    expect(Freethedream::Item.find_by(title: 'Generator').suggestions.pluck(:account_id)).to eq [sam.id]
    within('.freethedream-checklist__add') { expect(page).to have_button('Tag someone in what you’re adding', text: 'Tag') }
  end

  # Kommons "Fractals" (2026-11-22): a Komponent's fractals are checklists
  # on its own page, each assigned to people in the projekt.
  it "shows a Komponent's fractals as checklists on its page, and assigns them", :aggregate_failures do
    visit_kitchen
    kitchen = Freethedream::Project.find_by(title: 'Kitchen')
    Freethedream::Project.create!(title: 'Cooking', parent: kitchen, owner: bob.account)
    visit current_path

    within('.freethedream-fractal', text: 'Cooking') do
      expect(page).to have_text('Not assigned yet')
      fill_in placeholder: 'Add something to do', with: 'Spice run'
      send_keys :enter
      expect(page).to have_css('.freethedream-checklist__entry', text: 'Spice run')
      click_on 'Assign'
    end
    page.document.find('.privacy-dropdown__option', text: bob.account.display_name.presence || bob.account.username).click

    within('.freethedream-fractal', text: 'Cooking') do
      expect(page).to have_css(".people-row a[href='/@#{bob.account.username}']")
    end
    # Its spoke on the Komponent's wheel scrolls here; it isn't a page.
    within('.freethedream-wheel') { expect(page).to have_button('Cooking') }
    expect(Freethedream::Item.find_by(title: 'Spice run').projects.map(&:title)).to eq ['Cooking']
    expect(Freethedream::Assignment.sole).to have_attributes(account: bob.account)
  end

  # Kommons "drag and drop/move checklist items" (2026-11-22): the ⋯ menu on
  # a phone or from a keyboard, a drag on a computer.
  it 'moves a checklist entry into a fractal and back', :aggregate_failures do
    visit_kitchen
    kitchen = Freethedream::Project.find_by(title: 'Kitchen')
    Freethedream::Project.create!(title: 'Cooking', parent: kitchen, owner: bob.account)
    visit current_path
    within('.freethedream-checklist__add', match: :first) do
      fill_in placeholder: 'Add something to do', with: 'Spice run'
      send_keys :enter
    end

    click_on 'More for Spice run'
    page.document.find('.privacy-dropdown__option', text: 'Move to…').click
    page.document.find('.privacy-dropdown__option', text: 'Cooking').click
    within('.freethedream-fractal', text: 'Cooking') do
      expect(page).to have_css('.freethedream-checklist__entry', text: 'Spice run')
    end

    # A drag, as the browser sends it (dragstart, dragover, drop).
    page.execute_script(<<~JS)
      const entry = [...document.querySelectorAll('.freethedream-checklist__entry')].find((li) => li.textContent.includes('Spice run'));
      const target = document.querySelector('.freethedream-checklist__drop');
      const data = new DataTransfer();
      entry.dispatchEvent(new DragEvent('dragstart', { bubbles: true, dataTransfer: data }));
      target.dispatchEvent(new DragEvent('dragover', { bubbles: true, cancelable: true, dataTransfer: data }));
      target.dispatchEvent(new DragEvent('drop', { bubbles: true, cancelable: true, dataTransfer: data }));
    JS
    expect(page).to have_no_css('.freethedream-fractal .freethedream-checklist__entry', text: 'Spice run')
    expect(Freethedream::Item.find_by(title: 'Spice run').projects).to eq [kitchen]
  end

  # Tal, 2026-11-11: a Komponent's event is just scheduling a call, in its
  # own Kuddle.
  it 'schedules a call from a Komponent', :aggregate_failures do
    visit_kitchen
    within('#projekt-space-kalendar') { find('.space-shelf__action', text: 'New').click }
    within('.freethedream-call') do
      expect(page).to have_field('What it’s about', with: 'Kitchen call')
      click_on 'Schedule'
    end

    expect(page).to have_no_css('.freethedream-call')
    expect(page).to have_css('.space-card', text: 'Kitchen call')
    kitchen = Freethedream::Project.find_by!(title: 'Kitchen')
    event = Event.find_by!(title: 'Kitchen call')
    kuddle = HuddleSession.spaces.find_by!(freethedream_project: kitchen)
    expect(KornerAttachment.where(source_slug: 'kalendar', source_id: event.id, target_slug: 'huddle', target_id: kuddle.id)).to exist
    expect(KornerAttachment.where(source_slug: 'kalendar', source_id: event.id, target_slug: 'freethedream', target_id: kitchen.id)).to exist
    # Only the projekt sees it.
    expect(event.visible_to?(Fabricate(:account))).to be false
  end

  it "brings something on a Komponent's checklist" do
    visit_kitchen
    # Typed first, then the kind changed: what's typed stays.
    within('.freethedream-checklist__add') do
      fill_in placeholder: 'Add something to do', with: 'gas bottle'
      find('.freethedream-checklist__pick').click
    end
    page.document.find('.privacy-dropdown__option', text: 'Bring').click
    within('.freethedream-checklist__add') do
      expect(page).to have_field(placeholder: "Add what's needed", with: 'gas bottle')
      find_field(placeholder: "Add what's needed").send_keys :enter
    end

    within('.freethedream-checklist__entry', text: 'gas bottle') do
      expect(page).to have_css('.freethedream-checklist__kind', text: 'Bring')
      find('button[aria-pressed]', text: 'Bring').click
      expect(page).to have_css('button[aria-pressed=true]', text: 'Bringing')
    end
    expect(page).to have_css('.freethedream-checklist__entry--done', text: 'gas bottle')
  end

  # Kommons "Bringing multiples" (2026-11-26): a need is One unless you say
  # Many, which asks how many.
  it 'asks how many only once Many is picked', :aggregate_failures do
    visit_kitchen
    within('.freethedream-checklist__add') do
      find('.freethedream-checklist__pick').click
    end
    page.document.find('.privacy-dropdown__option', text: 'Bring').click
    within('.freethedream-checklist__add') do
      expect(page).to have_no_field(placeholder: 'How many')
      click_on 'Many'
      fill_in placeholder: 'How many', with: '6'
      fill_in placeholder: "Add what's needed", with: 'chairs'
      send_keys :enter
    end

    expect(page).to have_css('.freethedream-checklist__entry', text: 'chairs')
    expect(Freethedream::Item.find_by(title: 'chairs')).to have_attributes(quantity: 6)
  end

  # Tal, 2026-11-26: once someone is bringing the one that's needed, Bring
  # becomes Bring another, a second in case it's needed.
  it 'backs up someone bringing the one thing needed', :aggregate_failures do
    visit_kitchen
    kitchen = Freethedream::Project.find_by(title: 'Kitchen')
    sam = Fabricate(:account, username: 'sam', display_name: 'Sam')
    Freethedream::Membership.create!(project: kitchen.top, account: sam, state: :member)
    gas = Freethedream::Item.create!(kind: 'need', title: 'Gas bottle', quantity: 1, category: 'things', owner: sam, root_id: kitchen.top_id)
    gas.placements.create!(project: kitchen)
    Freethedream::Item.create!(kind: 'offer', need: gas, title: 'Gas bottle', quantity: 1, category: 'things', owner: sam, root_id: kitchen.top_id).placements.create!(project: kitchen)
    visit current_path

    within('.freethedream-checklist__entry', text: 'Gas bottle') do
      expect(page).to have_css(".people-row a[href='/@sam']")
      find('button[aria-pressed]', text: 'Bring another').click
      expect(page).to have_css('button[aria-pressed=true]', text: 'Bringing another')
    end
    expect(gas.offers.order(:id).pluck(:owner_id)).to eq [sam.id, bob.account.id]
  end

  # docs/spaces/freethedream.md, The Krew: the space badge goes to the Krew
  # made with the projekt, makes no other, and that Krew leads back.
  it "opens the emergence's own Krew, which leads back to it" do
    # The Krew page shows its people's avatars; a test account has none.
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    doof = Freethedream::Project.create!(title: 'Mini Doof', owner: bob.account)
    krew = doof.reload.krew

    # A projekt is its own thing (Tal, 2026-12-12): an address from when it
    # sat under its Krew comes back to Projekts.
    visit "/hub/krew/#{krew.slug}/p/#{doof.slug}"
    expect(page).to have_current_path("/hub/freethedream/p/#{doof.slug}")
    # No Krew row of its own: it is part of the Krew.
    expect(page).to have_no_css('.freethedream-dreamers')
    within('.korner-detail__part-of') { click_on krew.name }

    expect(page).to have_current_path("/hub/krew/#{krew.slug}")
    expect(page).to have_css('.krew-detail__projekts .space-card', text: 'Mini Doof')
    expect(Krew.count).to eq 1

    find('.krew-detail__projekts .space-card', text: 'Mini Doof').click
    expect(page).to have_current_path("/hub/freethedream/p/#{doof.slug}")

    # Its Krew is a link from it, in Part of (2026-12-22).
    within('.korner-detail__part-of') { click_on krew.name }
    expect(page).to have_current_path("/hub/krew/#{krew.slug}")
  end

  # docs/spaces/freethedream.md, Komponents (Tal, 2026-10-31): adding a
  # Komponent is its name and what it is about, and whoever made it can
  # remove it again from the menu.
  it 'adds a Komponent with just a name, and removes it from the menu' do
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    doof = Freethedream::Project.create!(title: 'Mini Doof', owner: bob.account)
    doof.reload.krew

    visit "/hub/freethedream/p/#{doof.slug}"
    click_on '+ Add a Komponent'
    within('.compose-shell') do
      expect(page).to have_no_text('Fractals to start with')
      expect(page).to have_no_text('What it needs')
      expect(page).to have_no_css('.konnect-row')
      fill_in placeholder: 'Sound, Design, Paperwork', with: 'Kitchen'
      click_on 'Add'
    end

    expect(page).to have_no_css('.compose-shell')
    within('.freethedream-wheel') { click_link 'Kitchen' }
    expect(page).to have_css('.korner-detail__title', text: 'Kitchen')
    find('.kronk-menu__trigger').click
    find('.kronk-menu__moon[title="Remove"]').click
    within('.confirm-dialog__panel') { click_on 'Remove' }

    expect(page).to have_current_path("/hub/freethedream/p/#{doof.slug}")
    expect(Freethedream::Project.where(title: 'Kitchen')).to be_empty
  end

  # Kommons, 2026-11-08 (Join Button, Sections, Make an event): whoever
  # makes a Komponent is in it, its page has no lists, and its Events have a
  # + for the whole projekt. Komponents are spokes on the projekt's wheel
  # (Tal, 2026-11-26), on top of its page.
  it 'shows Komponents on the wheel, puts their maker in them, and keeps the page plain' do
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    doof = Freethedream::Project.create!(title: 'Mini Doof', owner: bob.account, spaces: ['kalendar'])
    doof.reload.krew

    visit "/hub/freethedream/p/#{doof.slug}"
    within('#projekt-space-kalendar') { expect(page).to have_button('New') }
    expect(page).to have_no_text('needs met')

    click_on '+ Add a Komponent'
    within('.compose-shell') do
      fill_in placeholder: 'Sound, Design, Paperwork', with: 'Kitchen'
      click_on 'Add'
    end
    expect(page).to have_css('.freethedream-wheel .freethedream-wheel__spoke', text: 'Kitchen')

    within('.freethedream-wheel') { click_link 'Kitchen' }
    expect(page).to have_css('.korner-detail__title', text: 'Kitchen')
    expect(page).to have_css('.freethedream-join-gang', text: 'Joined')
    ['Thing Bringing', 'Actualise', 'On offer', 'Depends on'].each do |heading|
      expect(page).to have_no_css('.freethedream-section__title', text: heading)
    end
  end

  # Kommons, 2026-11-10 (Projekts and Krew work): a Komponent's page shows
  # who's in it as a row of pictures under its description.
  it "shows a Komponent's people as a row", :aggregate_failures do
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    doof = Freethedream::Project.create!(title: 'Mini Doof', owner: bob.account)
    doof.reload.krew
    Freethedream::Project.create!(title: 'Sound', description: 'Speakers, a desk and the long cable run', parent: doof, owner: bob.account)

    visit "/hub/freethedream/p/#{doof.slug}"
    expect(page).to have_css('.freethedream-wheel__spoke', text: 'Sound')

    click_on '+ Add a Komponent'
    within('.compose-shell') do
      fill_in placeholder: 'Sound, Design, Paperwork', with: 'Kitchen'
      click_on 'Add'
    end
    within('.freethedream-wheel') { click_link 'Kitchen' }

    expect(page).to have_css('.korner-detail__title', text: 'Kitchen')
    expect(page).to have_css(".people-row a[href='/@#{bob.account.username}']")
    expect(page).to have_no_text('Who’s in it')
  end

  # Kommons, 2026-11-08: Kuestions are the projekt's alone. With Kuestions
  # on, the projekt page has the row and a Komponent's page has none.
  it 'shows Kuestions on the projekt, not on its Komponents' do
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    doof = Freethedream::Project.create!(title: 'Mini Doof', owner: bob.account, spaces: ['kuestions'])
    doof.reload.krew
    Freethedream::Project.create!(owner: bob.account, title: 'Kitchen', parent: doof, root: doof)

    visit "/hub/freethedream/p/#{doof.slug}"
    expect(page).to have_css('.home-kuestions__card--ask')

    within('.freethedream-wheel') { click_link 'Kitchen' }
    expect(page).to have_css('.korner-detail__title', text: 'Kitchen')
    expect(page).to have_no_css('.home-kuestions')
  end

  # Tal, 2026-11-09: "event card on projekt should be standard", then the
  # same Events section as a Krew's.
  it "shows a projekt's events as a Krew's are", :aggregate_failures do
    doof = Freethedream::Project.create!(title: 'Mini Doof', owner: bob.account)
    doof.reload.krew
    event = Event.create!(account: bob.account, title: 'Set-up day', start_time: 3.days.from_now, end_time: 3.days.from_now + 2.hours)
    KornerAttachment.create!(source_slug: 'kalendar', source_id: event.id, target_slug: 'freethedream', target_id: doof.id,
                             kind: 'link', created_by_account: bob.account)

    visit "/hub/freethedream/p/#{doof.slug}"
    within('#projekt-space-kalendar') do
      expect(page).to have_css('h3', text: /events/i)
      expect(page).to have_link('Set-up day')
    end
  end

  # docs/spaces/freethedream.md, A projekt's spaces (Tal, 2026-11-09): its
  # spaces work as a Krew's do. Their squares are under its title (Tal,
  # 2026-11-26), and the foot of the page has no Spaces any more.
  it 'turns a space on from Konnect, with a square and a section', :aggregate_failures do
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    doof = Freethedream::Project.create!(title: 'Mini Doof', owner: bob.account)
    doof.reload.krew

    visit "/hub/freethedream/p/#{doof.slug}"
    expect(page).to have_css('.korner-detail__title', text: 'Mini Doof')
    expect(page).to have_no_css('.space-shelf')
    within('.konnected-squares') { click_on 'Konnect' }
    within('.attachment-picker') { click_on 'Kronikles' }

    expect(page).to have_no_css('.attachment-picker')
    within('.space-shelf') do
      expect(page).to have_css('h3', text: /kronikles/i)
      expect(page).to have_button('New')
    end
    within('.konnected-squares') { expect(page).to have_button('Kronikles') }
    expect(doof.reload.spaces).to eq ['kronikles']
    expect(page).to have_no_css('.attachment-section')
  end

  # Tal, 2026-12-13: "yes open konnect to everyone in the projekt".
  it 'lets anyone in a projekt Konnect, and turn on its Schedule', :aggregate_failures do
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    doof = Freethedream::Project.create!(title: 'Mayhem New Years', owner: Fabricate(:account))
    doof.add_member!(bob.account)

    visit "/hub/freethedream/p/#{doof.slug}"
    expect(page).to have_css('.korner-detail__title', text: 'Mayhem New Years')
    within('.konnected-squares') { click_on 'Konnect' }
    within('.attachment-picker') { click_on 'Schedule' }

    expect(page).to have_no_css('.attachment-picker')
    within('.konnected-squares') { expect(page).to have_button('Schedule') }
    expect(doof.reload.spaces).to include('schedule')
  end

  # Tal, 2026-11-26: what a page is Konnected to is a row of small squares
  # under its title; the pencil shows Diskonnect on each.
  it 'shows what a projekt is Konnected to as squares under its title', :aggregate_failures do
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    doof = Freethedream::Project.create!(title: 'Mini Doof', owner: bob.account)
    doof.reload.krew
    piece = ArtPiece.create!(owner: bob.account, title: 'Blue study')
    KornerAttachment.create!(source_slug: 'art', source_id: piece.id, target_slug: 'freethedream', target_id: doof.id,
                             kind: 'link', created_by_account: bob.account)

    visit "/hub/freethedream/p/#{doof.slug}"
    within('.konnected-squares') do
      expect(page).to have_css("a.konnected-square[title*='Blue study']")
      expect(page).to have_no_css('.space-tile__remove')
      click_on 'Change what’s Konnected'
      expect(page).to have_css(".space-tile__remove[title*='Diskonnect']")
    end
  end

  it "arranges a projekt's sections from Edit" do
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    doof = Freethedream::Project.create!(title: 'Mini Doof', owner: bob.account, spaces: %w(kalendar kronikles))
    doof.reload.krew

    visit "/hub/freethedream/p/#{doof.slug}"
    expect(page).to have_css('#projekt-space-kalendar h3', text: /events/i)
    find('.kronk-menu__trigger').click
    click_on 'Edit'
    within('.compose-shell') do
      expect(page).to have_css('.arrange-list__label', text: 'Events')
      expect(page).to have_no_css('.arrange-list__label', text: 'Activity')
      click_on 'Move Kronikles up'
      click_on 'Save'
    end

    expect(page).to have_no_css('.compose-shell')
    expect(doof.reload.section_order).to eq %w(kronikles kalendar)
  end

  # docs/spaces/freethedream.md, The threshold (Tomas's proposal
  # "Threshold Meter", 2026-11-17): set in Edit, a meter on the page, and
  # Begun once it's reached.
  it 'sets a threshold in Edit and shows it as a meter', :aggregate_failures do
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    doof = Freethedream::Project.create!(title: 'Mini Doof', owner: bob.account)
    doof.reload.krew

    visit "/hub/freethedream/p/#{doof.slug}"
    expect(page).to have_css('.korner-detail__title', text: 'Mini Doof')
    expect(page).to have_no_css('.freethedream-threshold')
    find('.kronk-menu__trigger').click
    click_on 'Edit'
    within('.compose-shell') do
      fill_in 'People in it', with: '3'
      click_on 'Save'
    end

    within('.freethedream-threshold') do
      expect(page).to have_css('[role="meter"][aria-valuenow="1"][aria-valuemax="3"]')
      expect(page).to have_text('1 of 3')
    end

    Freethedream::Membership.create!(project: doof, account: Fabricate(:account), state: :member)
    Freethedream::Membership.create!(project: doof, account: Fabricate(:account), state: :member)
    visit "/hub/freethedream/p/#{doof.slug}"
    expect(page).to have_css('.freethedream-threshold--begun', text: /Begun/)
  end

  # docs/spaces/freethedream.md, Chat (Tal, 2026-11-09): Talk becomes the
  # projekt's own Nudges chat, turned on in Edit as a Krew's is in Settings.
  # It is a window on the projekt's page (Kommons "Recent Messages",
  # 2026-12-11).
  it 'turns its chat on from Edit and chats on its page', :aggregate_failures do
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    doof = Freethedream::Project.create!(title: 'Mini Doof', owner: bob.account)
    doof.reload.krew

    visit "/hub/freethedream/p/#{doof.slug}"
    expect(page).to have_css('.korner-detail__title', text: 'Mini Doof')
    expect(page).to have_no_css('.krew-detail__chat')
    find('.kronk-menu__trigger').click
    click_on 'Edit'
    within('.compose-shell') do
      find('[role="switch"]').click
      click_on 'Save'
    end

    within('.konnected-squares') { expect(page).to have_button('Chat') }
    within('.krew-detail__chat') do
      find('.nudges-composer textarea').fill_in(with: 'Who has the urn?')
      click_button(class: 'nudges-composer__send')
      expect(page).to have_text('Who has the urn?')
    end
    expect(Nudges::Conversation.find_by(kind: 'projekt', freethedream_project: doof).messages.last.body).to eq 'Who has the urn?'
  end

  # Its Chat page had a sidebar tile (2026-11-30); the chat is on the
  # projekt's page now, and the old address goes there (Kommons "Wide
  # screen", 2026-12-11).
  it 'takes the old Chat address to the chat on its page', :aggregate_failures do
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    doof = Freethedream::Project.create!(title: 'Mini Doof', owner: bob.account, spaces: ['nudges'])

    visit "/hub/freethedream/p/#{doof.slug}/chat"
    expect(page).to have_current_path("/hub/freethedream/p/#{doof.slug}")
    within('.krew-detail__chat') do
      find('.nudges-composer textarea').fill_in(with: 'Who has the urn?')
      click_button(class: 'nudges-composer__send')
      expect(page).to have_text('Who has the urn?')
    end
  end

  # Tal, 2026-11-26: the projekt's wheel, then your dashboard: what you're
  # signed up to, tagged in and part of, and what happened around you,
  # each compact with See all. Yours sits beside the projekt's sections
  # (Kommons "Wide screen", 2026-12-11; a sidebar page 2026-11-30 to 12-11),
  # under the wheel.
  it 'shows the wheel on top and what is yours beside its sections', :aggregate_failures do
    visit_kitchen
    doof = seed_dashboard(Freethedream::Project.find_by(title: 'Kitchen'))

    visit "/hub/freethedream/p/#{doof.slug}"
    within('.freethedream-wheel') { expect(page).to have_link('Kitchen') }
    expect(page).to have_no_css('.projekt-frame__nav')
    within('.freethedream-layout__aside .freethedream-dashboard') do
      within('.freethedream-section', text: /Signed up to/i) { expect(page).to have_text('Set out chairs') }
      within('.freethedream-section', text: /Your Komponents/i) { expect(page).to have_link('Kitchen') }
      within('.freethedream-section', text: /Around you/i) { expect(page).to have_text('Set out chairs') }
      within('.freethedream-section', text: /Tagged in/i) do
        expect(page).to have_css('.freethedream-rows > li', count: 4)
        click_on 'See all 5'
        expect(page).to have_css('.freethedream-rows > li', count: 5)
        expect(page).to have_button('Show less')
      end
    end
  end

  # Tal, 2026-11-26: a Komponent's wheel has its elements as spokes, and
  # tapping one goes down to its section on the same page.
  it "scrolls to an element from the Komponent's wheel", :aggregate_failures do
    visit_kitchen
    kitchen = Freethedream::Project.find_by(title: 'Kitchen')
    cooking = Freethedream::Project.create!(title: 'Cooking', parent: kitchen, owner: bob.account)
    visit current_path

    path = current_path
    within('.freethedream-wheel') { click_on 'Cooking' }
    expect(page).to have_current_path(path)
    expect(page).to have_css("#fractal-#{cooking.id}", text: 'Cooking')
    expect(page).to have_button('+ Add an element')
  end

  # Sam asks bob to set out chairs, which bob is on, and tags bob in five
  # pots to bring.
  def seed_dashboard(kitchen)
    doof = kitchen.top
    sam = Fabricate(:account, username: 'sam', display_name: 'Sam')
    Freethedream::Membership.create!(project: doof, account: sam, state: :member)
    chairs = Freethedream::Item.create!(kind: 'job', title: 'Set out chairs', owner: sam, root_id: doof.id)
    chairs.placements.create!(project: kitchen)
    chairs.claims.create!(account: bob.account)
    5.times do |n|
      thing = Freethedream::Item.create!(kind: 'need', title: "Pot #{n + 1}", quantity: 1, category: 'things', owner: sam, root_id: doof.id)
      thing.placements.create!(project: kitchen)
      thing.suggestions.create!(account: bob.account, suggested_by: sam)
    end
    Freethedream::Activity.log!(project: kitchen, account: sam, verb: 'need_added', item: chairs, title: 'Set out chairs')
    doof
  end

  def visit_kitchen
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    doof = Freethedream::Project.create!(title: 'Mini Doof', owner: bob.account, kind: 'gathering')
    kitchen = Freethedream::Project.create!(title: 'Kitchen', parent: doof, owner: bob.account)
    visit "/hub/freethedream/p/#{kitchen.slug}"
    expect(page).to have_css('.korner-detail__title', text: 'Kitchen')
  end
end
