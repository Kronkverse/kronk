# frozen_string_literal: true

require 'rails_helper'

# docs/spaces/hub.md, The grid: the korners you are tuned in to, then the
# ones you are not under "Tuned out"; the toggle on a tile moves it across.
RSpec.describe 'The Hub', :js, :streaming do
  include ProfileStories

  let(:email)               { 'test@example.com' }
  let(:password)            { 'password' }
  let(:confirmed_at)        { Time.zone.now }
  let(:finished_onboarding) { true }

  before do
    as_a_logged_in_user
    # The home feed asks the Huddle server how full the room is; there is none here.
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
  end

  it 'tunes out of a korner from its tile and back in again' do
    visit '/hub'

    expect(page).to have_css('.hub-page__section-label', text: /tuned out/i)
    expect(page).to have_css('.hub-page__board:not(.hub-page__board--out) [data-slug="booth"]')
    # A new member starts with a few korners; the rest wait under Tuned out.
    expect(page).to have_css('.hub-page__board--out .hub-page__tile--off[data-slug="karporn"]')
    expect(page).to have_no_text('Coming to Kronk')

    find('[data-slug="booth"] .hub-page__tile-tune').click
    expect(page).to have_css('.hub-page__board--out [data-slug="booth"] .hub-page__tile-tune[aria-pressed="false"]')
    Timeout.timeout(Capybara.default_max_wait_time) do
      sleep 0.1 until bob.account.korner_tune_outs.exists?(korner_slug: 'booth')
    end

    find('[data-slug="booth"] .hub-page__tile-tune').click
    expect(page).to have_css('.hub-page__board:not(.hub-page__board--out) [data-slug="booth"]')
    Timeout.timeout(Capybara.default_max_wait_time) do
      sleep 0.1 until bob.account.tuned_in_to?('booth')
    end

    # Tuned out or not, a tile still opens its korner.
    find('[data-slug="karporn"] .hub-page__tile-link').click
    expect(page).to have_current_path('/hub/karporn')
  end
end
