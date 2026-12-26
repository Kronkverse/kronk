# frozen_string_literal: true

require 'rails_helper'

# docs/spaces/krew.md, The surfaces. Since decisions.md, 2026-10-31 the
# spaces come first, the chat is a space the Krew Konnects, and a section
# shows only once the Krew has that thing. Since 2026-11-08 every space it
# has on is its own section of cards, and its tile scrolls there.
RSpec.describe 'Krew page', :js, :streaming do
  include ProfileStories

  let(:email)               { 'test@example.com' }
  let(:password)            { 'password' }
  let(:confirmed_at)        { Time.zone.now }
  let(:finished_onboarding) { true }

  let(:krew) do
    Krew.create!(slug: 'growers', name: 'Growers', access: 'open', seeded_by: bob.account, last_activity_at: Time.current).tap do |k|
      k.krew_memberships.create!(account: bob.account, role: 'seeder', source: 'direct')
      %w(albutts kalendar map nudges).each { |korner| k.krew_korners.create!(korner: korner) }
    end
  end

  before { as_a_logged_in_user }

  def plus_moon
    find('.kronk-menu__trigger').click
    find('.kronk-menu__moon[title^="Post to"], .kronk-menu__moon[title^="New"]')['title']
  ensure
    find('.kronk-menu__trigger').click
  end

  # Tal, 2026-11-11: a Krew in the list shows who's in it as faces, not a
  # count and an age.
  it "lists each Krew with its people's faces", :aggregate_failures do
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    krew.krew_memberships.create!(account: Fabricate(:account, username: 'sam'), role: 'member', source: 'direct')
    visit '/hub/krew'

    within('.krew-page__row', text: 'Growers') do
      expect(page).to have_css('.people-row .people-row__person', count: 2)
      expect(page).to have_no_css('.people-row a')
      expect(page).to have_no_text('members')
    end
  end

  # docs/spaces/krew.md (2026-12-15): the squares along the top of the
  # dashboard, the chat's section below it.
  it 'puts the squares at the top, then the chat' do
    visit "/hub/krew/#{krew.slug}"

    expect(page).to have_css('.krew-detail__chat')
    expect(page).to have_css('.konnected-squares')
    expect(page).to have_no_text("What's happening")
    chat_after_squares = page.evaluate_script(<<~JS)
      !!(document.querySelector('.konnected-squares').compareDocumentPosition(
        document.querySelector('.krew-detail__chat')) & Node.DOCUMENT_POSITION_FOLLOWING)
    JS
    expect(chat_after_squares).to be true
    expect(plus_moon).to eq 'Post to Growers'
  end

  it 'shows a Krew with nothing Konnected as its header, Konnect and its posts' do
    krew.krew_korners.destroy_all
    visit "/hub/krew/#{krew.slug}"

    within('.konnected-squares') { expect(page).to have_button('Konnect') }
    expect(page).to have_css('.konnected-squares__row > li', count: 1)
    expect(page).to have_no_css('.krew-detail__chat')
    expect(page).to have_no_css('.krew-detail__projekts')
    expect(page).to have_no_css('.krew-detail__kuddles')
  end

  # decisions.md, 2026-10-25: Konnect is the one way in. A space's square
  # shows once the Krew has it; there is no separate Add a space.
  it 'has a square for each space the Krew has, then Konnect' do
    krew.krew_korners.find_by(korner: 'kalendar').destroy
    visit "/hub/krew/#{krew.slug}"

    within('.konnected-squares') do
      expect(page).to have_button('Albutts')
      expect(page).to have_no_button('Kalendar')
      # Map has no Krew part yet, so it has no square.
      expect(page).to have_no_button('Map')
      expect(page).to have_no_button(/Add a space/i)
    end
    expect(all('.konnected-squares__row > li').last).to have_button('Konnect')
  end

  it 'opens the Konnect picker straight from Konnect' do
    visit "/hub/krew/#{krew.slug}"
    within('.konnected-squares') { click_on 'Konnect' }

    expect(page).to have_css('.attachment-picker', text: 'Konnect something')
  end

  # Tal, 2026-11-08: Konnecting Albutts or Kalendar turns the space on and
  # goes to its section, whose New makes one for the Krew.
  it 'turns Albums on from Konnect, and its New makes a Krew album' do
    krew.krew_korners.find_by(korner: 'albutts').destroy
    visit "/hub/krew/#{krew.slug}"
    within('.konnected-squares') { click_on 'Konnect' }
    within('.attachment-picker') { click_on 'Albutts' }

    expect(page).to have_no_css('.attachment-picker')
    within('.krew-detail__albums') { click_on 'New' }

    expect(page).to have_current_path("/hub/albutts/composer?krew=#{krew.id}")
    expect(krew.krew_korners.pluck(:korner)).to include('albutts')
  end

  it 'turns Kalendar on from Konnect, and its New makes an event for the Krew' do
    krew.krew_korners.find_by(korner: 'kalendar').destroy
    visit "/hub/krew/#{krew.slug}"
    within('.konnected-squares') { click_on 'Konnect' }
    within('.attachment-picker') { click_on 'Kalendar' }

    expect(page).to have_no_css('.attachment-picker')
    within('.krew-detail__events') { click_on 'New' }

    expect(page).to have_current_path("/hub/kalendar/composer?konnect=krew:#{krew.id}")
    expect(page).to have_css('.compose-shell', text: 'New event')
  end

  # docs/spaces/huddle.md, A space's own Kuddle (Tal, 2026-11-10).
  it 'gives the Krew its own Kuddle from the Konnect picker' do
    visit "/hub/krew/#{krew.slug}"
    within('.konnected-squares') { click_on 'Konnect' }
    within('.attachment-picker') { click_on 'Huddle' }

    within('#krew-kuddles .kuddle-frame') { expect(page).to have_link('Growers') }
    expect(HuddleSession.spaces.where(krew: krew).count).to eq 1
  end

  # decisions.md, 2026-11-11: an event's call in the Krew's own Kuddle.
  it "holds an event's call in the Krew's own Kuddle", :aggregate_failures do
    visit "/hub/kalendar/composer?konnect=krew:#{krew.id}"
    within('.compose-shell') do
      find('input[placeholder="What is happening?"]').set('Krew meeting')
      check 'Call in the Krew’s Kuddle'
      click_on 'Post it'
    end

    expect(page).to have_current_path('/hub/kalendar/krew-meeting')
    expect(page).to have_link('Join the call')
    kuddle = HuddleSession.spaces.find_by!(krew: krew)
    expect(KornerAttachment.where(source_slug: 'kalendar', target_slug: 'huddle', target_id: kuddle.id)).to exist
  end

  it 'shows each space it has as a section of cards, ending in New', :aggregate_failures do
    visit "/hub/krew/#{krew.slug}"

    %w(.krew-detail__albums .krew-detail__events).each do |section|
      within(section) do
        expect(page).to have_css('.space-grid--row .space-shelf__action', text: 'New')
        expect(page).to have_no_css('.space-shelf__action', text: 'Add existing')
      end
    end
    expect(plus_moon).to eq 'Post to Growers'
  end

  it 'reads and sends in the Krew chat on the page' do
    sam = Fabricate(:account, username: 'sam', display_name: 'Sam')
    krew.krew_memberships.create!(account: sam, role: 'member', source: 'direct')
    Nudges::Conversation.krew_for!(krew).messages.create!(author_account: sam, body: 'Seeds are in')
    visit "/hub/krew/#{krew.slug}"

    within('.krew-detail__chat') do
      expect(page).to have_text('Seeds are in')
      expect(page).to have_link('Open in Nudges')
      find('.nudges-composer textarea').fill_in(with: 'On my way')
      click_button(class: 'nudges-composer__send')
      expect(page).to have_text('On my way')
    end

    within('.konnected-squares') { click_on 'Chat' }
    expect(page).to have_css('.krew-detail__chat')

    # Open in Nudges lands on this chat, picked out in the list.
    click_on 'Open in Nudges'
    expect(page).to have_current_path(%r{\A/nudges/\d+\z})
    expect(page).to have_css('.nudges-row--active', text: 'Growers')
    expect(page).to have_text('On my way')
  end

  it 'opens People from the faces, with the people asking to join' do
    sam = Fabricate(:account, username: 'sam', display_name: 'Sam')
    KrewJoinRequest.create!(krew: krew, account: sam)
    visit "/hub/krew/#{krew.slug}"

    expect(page).to have_css('.krew-detail__faces-asking', text: '1 asking to join')
    # Invite is also on the wheel (2026-12-15); People is closed until asked.
    expect(page).to have_no_css('.krew-detail__people')
    find('.krew-detail__faces').click

    within('.krew-detail__people') do
      expect(page).to have_text('Sam')
      expect(page).to have_button('Let them in')
      expect(page).to have_button('Invite people')
      expect(page).to have_css('.person-row', text: '@bob')
    end

    find('.krew-detail__faces').click
    expect(page).to have_no_css('.krew-detail__people')
  end

  # decisions.md, 2026-10-27: a new Krew's spaces come from Konnect, not a
  # list to tick, and a requirement left unfinished stops it being made
  # instead of being dropped.
  it 'offers plain access choices and no list of spaces' do
    visit '/hub/krew/composer'

    within('.compose-shell') do
      expect(page).to have_no_text('Korners')
      expect(page).to have_no_text(/invite link/i)
      expect(page).to have_css('.konnect-row')
      expect(page).to have_css('.krew-composer__radio', count: 4)
      expect(page).to have_field('Open', type: 'radio', checked: true, visible: :all)
    end
  end

  it 'holds back a Krew until its requirement is finished' do
    visit '/hub/krew/composer'

    within('.compose-shell') do
      find('.compose-title').fill_in(with: 'Seed savers')
      find('.krew-composer__radio', text: 'Has requirements').click
      click_on '+ Add requirement'
      expect(page).to have_no_css('option', text: 'Vouched by a member')
      find('.compose-shell__submit').click

      expect(page).to have_text('Name a region, or remove this requirement.')
    end
    expect(Krew.where(name: 'Seed savers')).to be_empty

    within('.compose-shell') do
      fill_in 'Region (e.g. Melbourne)', with: 'Melbourne'
      find('.compose-shell__submit').click
    end

    expect(page).to have_current_path(%r{/hub/krew/seed-savers})
    krew = Krew.find_by!(name: 'Seed savers')
    expect(krew.access).to eq 'requirement_gated'
    expect(krew.krew_requirements.pluck(:kind)).to eq ['located_in']
  end

  # Kommons "Navigating Krews" (Tal, 2026-11-09): an event opened from the
  # Krew lives in Kalendar, and its back badge returns to the Krew.
  it 'goes back to the Krew from an event opened on it' do
    status = Fabricate(:status, account: bob.account, text: 'Working bee', visibility: 'public')
    status.krews << krew
    Event.create!(account: bob.account, status: status, title: 'Working bee', start_time: 2.days.from_now, end_time: 2.days.from_now + 3.hours)

    visit "/hub/krew/#{krew.slug}"
    within('.krew-detail__events') { click_on 'Working bee' }

    expect(page).to have_current_path(%r{\A/hub/kalendar/})
    find('.space-badge', text: 'Growers').click
    expect(page).to have_current_path("/hub/krew/#{krew.slug}")
  end
end
