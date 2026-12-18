# frozen_string_literal: true

require 'rails_helper'

# docs/spaces/kalendar.md, Schedule (Tal, 2026-11-18): an event has one
# schedule. Konnected to a projekt, it's kept from the projekt's page and
# the event shows the same lines, as a grid with a column for each day.
RSpec.describe 'Event schedule', :js, :streaming do
  include ProfileStories

  let(:email)               { 'test@example.com' }
  let(:password)            { 'password' }
  let(:confirmed_at)        { Time.zone.now }
  let(:finished_onboarding) { true }

  let(:starts) { 5.days.from_now.change(hour: 10) }
  let(:event) do
    Event.create!(account: bob.account, title: 'Mini Doof', start_time: starts, end_time: starts + 1.day + 8.hours)
  end

  before { as_a_logged_in_user }

  def add_line(what, day:, start:, until_time: nil)
    click_on 'Add', exact: true
    # The sheet opens in a portal, outside whatever section the button is in.
    within(page.document.find('.compose-shell')) do
      fill_in placeholder: 'What happens', with: what
      fill_in 'Day', with: day
      fill_in 'Starts', with: Time.zone.parse(start)
      fill_in 'Ends (optional)', with: Time.zone.parse(until_time) if until_time
      click_on 'Save'
    end
    expect(page.document).to have_no_css('.compose-shell')
  end

  # Capybara sets a time field by script, which a React-controlled input
  # never hears; set it through the native setter, as typing would.
  def set_time(field, value)
    page.execute_script(<<~JS, field, value)
      Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value').set.call(arguments[0], arguments[1]);
      arguments[0].dispatchEvent(new Event('input', { bubbles: true }));
    JS
  end

  # The full sheet, its day and time set as typed (set_time).
  def add_line_as_typed(what, day:, start:)
    click_on 'Add', exact: true
    within(page.document.find('.compose-shell')) do
      fill_in placeholder: 'What happens', with: what
      set_time(find_field('Day'), day.iso8601)
      set_time(find_field('Starts'), start)
      click_on 'Save'
    end
    expect(page.document).to have_no_css('.compose-shell')
  end

  def konnect_to_projekt
    doof = Freethedream::Project.create!(title: 'Doof crew', owner: bob.account, spaces: %w(kalendar schedule))
    KornerAttachment.create!(source_slug: 'kalendar', source_id: event.id, target_slug: 'freethedream', target_id: doof.id,
                             kind: 'link', created_by_account: bob.account)
    doof
  end

  it "is kept from the projekt's page, a line at a time", :aggregate_failures do
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    doof = konnect_to_projekt

    visit "/hub/freethedream/p/#{doof.slug}"
    within('.event-schedule--projekt') do
      expect(page).to have_link('Mini Doof')
      # Empty, it is already the event's frame (Kommons "Schedule", 2026-12-11).
      expect(page).to have_css('.event-schedule__bound', text: /starts/i)
      add_line('Doors', day: starts.to_date, start: '10:00')
      add_line('Long table dinner', day: starts.to_date + 1, start: '18:30', until_time: '20:00')
      expect(page).to have_css('.event-schedule__day', count: 2)
    end
    expect(event.schedule_lines.pluck(:title)).to contain_exactly('Doors', 'Long table dinner')
  end

  it 'shows the same lines on the event, a column for each day', :aggregate_failures do
    konnect_to_projekt
    event.schedule_lines.create!(day: starts.to_date, start_minute: 600, title: 'Doors')
    event.schedule_lines.create!(day: starts.to_date + 1, start_minute: 1110, end_minute: 1200, title: 'Long table dinner')

    visit "/hub/kalendar/#{event.id}"
    within('#event-schedule') do
      expect(page).to have_text('Kept by the people in Doof crew.')
      expect(page).to have_css('.event-schedule__day', count: 2)
      expect(page).to have_css('.event-schedule__what', text: 'Long table dinner')
      expect(page).to have_text('until')
      find('.event-schedule__entry', text: 'Doors').click
    end
    within('.compose-shell') do
      fill_in placeholder: 'What happens', with: 'Doors open'
      click_on 'Save'
    end
    expect(page).to have_css('.event-schedule__what', text: 'Doors open')
    expect(event.schedule_lines.pluck(:title)).to contain_exactly('Doors open', 'Long table dinner')
  end

  # Kommons "Schedule" (Tal, 2026-12-11): a Kalendar tool, turned on from
  # Konnect; a projekt doesn't have one until then.
  it 'is turned on from Konnect on a projekt', :aggregate_failures do
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    doof = Freethedream::Project.create!(title: 'Doof crew', owner: bob.account)

    visit "/hub/krew/#{doof.reload.krew.slug}/p/#{doof.slug}"
    expect(page).to have_css('.korner-detail__title', text: 'Doof crew')
    expect(page).to have_no_css('.event-schedule--projekt')
    within('.konnected-squares') { click_on 'Konnect' }
    within('.attachment-picker') { click_on 'Schedule' }

    expect(page).to have_no_css('.attachment-picker')
    # With no event it is the projekt's own (Tal, 2026-12-13).
    within('.event-schedule--projekt') { expect(page).to have_button('Add', exact: true) }
    within('.konnected-squares') { expect(page).to have_button('Schedule') }
    expect(doof.reload.spaces).to contain_exactly('kalendar', 'schedule')
  end

  # Tal, 2026-12-13: "should be able to create a schedule without needing
  # to create/konnect an event first".
  it 'is kept on a projekt with no event', :aggregate_failures do
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    doof = Freethedream::Project.create!(title: 'Doof crew', owner: bob.account, spaces: %w(kalendar schedule))
    day = starts.to_date

    visit "/hub/krew/#{doof.reload.krew.slug}/p/#{doof.slug}"
    within('.event-schedule--projekt') do
      expect(page).to have_no_text('Konnect an event')
      find('.event-schedule__quick-what').fill_in(with: 'Tal arrives')
      set_time(find('.event-schedule__quick-day'), day.iso8601)
      set_time(find('.event-schedule__quick-time'), '16:00')
      click_on 'Quick add'
      expect(page).to have_css('.event-schedule__what', text: 'Tal arrives')
      # No event to frame it: no Starts or Ends, and the day has its date.
      expect(page).to have_no_css('.event-schedule__bound')
      expect(page).to have_css('.event-schedule__day', count: 1)
      add_line_as_typed('Long table dinner', day: day + 1, start: '18:30')
      expect(page).to have_css('.event-schedule__day', count: 2)
    end
    expect(doof.schedule_lines.pluck(:title, :start_minute)).to contain_exactly(['Tal arrives', 960], ['Long table dinner', 1110])
    expect(Event.count).to eq 0
  end

  # Kommons "Schedule" (Tal, 2026-12-11): a small thing in one step.
  it 'takes a small line in one step, and stays open for the next', :aggregate_failures do
    visit "/hub/kalendar/#{event.id}"
    within('#event-schedule') do
      find('.event-schedule__quick-what').fill_in(with: 'Tal arrives')
      set_time(find('.event-schedule__quick-time'), '16:00')
      click_on 'Quick add'
      expect(page).to have_css('.event-schedule__what', text: 'Tal arrives')
      expect(find('.event-schedule__quick-what').value).to eq ''
    end
    expect(event.schedule_lines.pluck(:title, :start_minute)).to eq [['Tal arrives', 960]]
  end

  it 'reads as a list on a one-day event, for its host to keep' do
    one_day = Event.create!(account: bob.account, title: 'Swim', start_time: starts, end_time: starts + 3.hours)
    one_day.schedule_lines.create!(day: starts.to_date, start_minute: 600, title: 'Warm up')

    visit "/hub/kalendar/#{one_day.id}"
    within('#event-schedule') do
      expect(page).to have_no_css('.event-schedule__day')
      expect(page).to have_css('.event-schedule__what', text: 'Warm up')
      # Quick add waits for something written; Add (the full sheet) is always there.
      expect(page).to have_button('Add', exact: true)
    end
  end
end
