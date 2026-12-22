# frozen_string_literal: true

require 'rails_helper'

# docs/spaces/kalendar.md and decisions.md (2026-12-22): what an event is
# Konnected to lives on its page. "Part of" names its Krew and projekt; each
# has a live section; their squares jump there.
RSpec.describe 'Event spaces', :js, :streaming do
  include ProfileStories

  let(:email)               { 'test@example.com' }
  let(:password)            { 'password' }
  let(:confirmed_at)        { Time.zone.now }
  let(:finished_onboarding) { true }

  let(:starts) { 5.days.from_now.change(hour: 10) }
  let(:event) { Event.create!(account: bob.account, title: 'Ember', start_time: starts, end_time: starts + 4.hours) }
  let(:krew) do
    Krew.create!(slug: 'mayhem', name: 'Mayhem New Years', access: 'open', seeded_by: bob.account, last_activity_at: Time.current).tap do |k|
      k.krew_memberships.create!(account: bob.account, role: 'seeder', source: 'direct')
      k.krew_korners.create!(korner: 'nudges')
    end
  end
  let(:projekt) { Freethedream::Project.create!(title: 'Mayhem 2027', owner: bob.account) }

  before { as_a_logged_in_user }

  def konnect(slug, id)
    KornerAttachment.create!(source_slug: 'kalendar', source_id: event.id, target_slug: slug, target_id: id,
                             kind: 'link', created_by_account: bob.account)
  end

  describe 'Konnected to a Krew and a projekt' do
    before do
      ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
      sam = Fabricate(:account, username: 'sam', display_name: 'Sam')
      krew.krew_memberships.create!(account: sam, role: 'member', source: 'direct')
      Nudges::Conversation.krew_for!(krew).messages.create!(author_account: sam, body: 'Bring the lanterns')
      konnect('krew', krew.id)
      konnect('freethedream', projekt.id)
      visit "/hub/kalendar/#{event.id}"
    end

    it 'names what it is part of and shows each one live', :aggregate_failures do
      within('.korner-detail__part-of') do
        expect(page).to have_link('Mayhem New Years')
        expect(page).to have_link('Mayhem 2027')
      end
      within("#event-space-krew-#{krew.id}") do
        expect(page).to have_css('.korner-section-heading', text: /Mayhem New Years/i)
        expect(page).to have_css('.event-spaces__faces', text: '2 in this Krew')
        expect(page).to have_text('Bring the lanterns')
        expect(page).to have_css('.nudges-composer textarea')
      end
      expect(page).to have_css("#event-space-freethedream-#{projekt.id} .korner-section-heading", text: /Mayhem 2027/i)
    end

    it "keeps the Krew's square on the page, jumping to its section", :aggregate_failures do
      expect(page).to have_css("#event-space-krew-#{krew.id}")
      here = page.current_path
      within('.konnected-squares') do
        expect(page).to have_no_link(href: "/hub/krew/#{krew.slug}")
        find("button.konnected-square[aria-label*='Mayhem New Years']").click
      end
      expect(page).to have_current_path(here)
    end
  end

  # Phase 2 (2026-12-22): a Konnected album is its photos, live.
  it "shows a Konnected album's photos, to open and add to", :aggregate_failures do
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    album = Album.create!(owner: bob.account, title: 'Ember photos', visibility: :public)
    media = Fabricate(:media_attachment, account: bob.account)
    status = Fabricate(:status, account: bob.account, media_attachments: [media])
    AlbumPhoto.create!(album: album, contributor: bob.account, status: status)
    konnect('albutts', album.id)

    visit "/hub/kalendar/#{event.id}"

    # It loads after the event and its Konnections.
    expect(page).to have_css("#event-space-albutts-#{album.id}", wait: 15)
    within("#event-space-albutts-#{album.id}") do
      expect(page).to have_css('.korner-section-heading', text: /Ember photos/i)
      expect(page).to have_css('.albutts-photo', count: 1)
      expect(page).to have_button('Add photos')
      expect(page).to have_link('Open the album')
    end
    # Not a second time as a card further down.
    expect(page).to have_no_css('.konnected-cards', text: 'Ember photos')
    find("#event-space-albutts-#{album.id} .albutts-photo__trigger").click
    expect(page).to have_css('.albutts-lightbox', text: 'Ember photos')
  end

  # The header is a Krew's (2026-12-22): its description, then who's going.
  it "heads the page like a Krew's, with who's going", :aggregate_failures do
    event.update!(description: 'A night by the fire.')
    event.rsvps.create!(account: bob.account, status: :going)

    visit "/hub/kalendar/#{event.id}"

    within('.korner-detail') do
      expect(page).to have_css('.korner-detail__description', text: 'A night by the fire.')
      expect(page).to have_css('.korner-detail__faces', text: '1 going')
    end
    find('.event-detail__faces').click
    expect(page).to have_css('#event-going', text: /going/i)
  end

  it 'shows nothing extra when it is Konnected to no Krew or projekt' do
    visit "/hub/kalendar/#{event.id}"

    expect(page).to have_css('.korner-detail', text: 'Ember')
    expect(page).to have_no_css('.korner-detail__part-of')
    expect(page).to have_no_css('.event-spaces')
  end
end
