# frozen_string_literal: true

require 'rails_helper'

# docs/spaces/profile.md, Me: the wheel stays round your avatar on the
# dashboard, and your avatar opens your own profile (Tal 2026-12-13).
RSpec.describe 'Me wheel', :js, :streaming do
  include ProfileStories

  let(:finished_onboarding) { true }

  before { as_a_logged_in_user }

  it 'shows the spokes without opening anything, and has no Profile spoke' do
    visit '/me'

    expect(page).to have_css('.me-dash .kronk-wheel__spoke', text: frontend_translations('me_hub.mates'))
    expect(page).to have_no_css('.kronk-wheel__spoke', text: 'Profile')
  end

  it 'opens your profile from your avatar' do
    visit '/me'

    find('.kronk-wheel__centre').click

    expect(page).to have_current_path('/@bob')
  end
end
