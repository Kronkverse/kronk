# frozen_string_literal: true

require 'rails_helper'

# docs/spaces/kuestions.md, Kuestions in a Krew; decisions.md 2026-11-08:
# Kuestions is a space a Krew turns on, and its Ask is a small composer.
RSpec.describe 'Kuestions in a Krew', :js, :streaming do
  include ProfileStories

  let(:email)               { 'test@example.com' }
  let(:password)            { 'password' }
  let(:confirmed_at)        { Time.zone.now }
  let(:finished_onboarding) { true }

  let(:asker) { Fabricate(:account, username: 'ash') }
  let(:krew) do
    Krew.create!(slug: 'growers', name: 'Growers', access: 'open', seeded_by: bob.account, last_activity_at: Time.current).tap do |k|
      k.krew_memberships.create!(account: bob.account, role: 'seeder', source: 'direct')
      k.krew_memberships.create!(account: asker, role: 'member', source: 'direct')
    end
  end

  before { as_a_logged_in_user }

  def turn_on_kuestions
    krew.krew_korners.create!(korner: 'kuestions')
  end

  it 'turns Kuestions on from Konnect, with Ask first', :aggregate_failures do
    visit "/hub/krew/#{krew.slug}"
    within('.konnected-squares') { click_on 'Konnect' }
    within('.attachment-picker') { click_on 'Kuestions' }

    within('.krew-detail__kuestions') do
      expect(page).to have_css('.space-grid__cell:first-child .home-kuestions__card--ask', text: 'Ask')
    end
    within('.konnected-squares') { expect(page).to have_button('Kuestions') }
    expect(page).to have_no_css('.attachment-picker')
    expect(krew.krew_korners.pluck(:korner)).to include('kuestions')
  end

  it 'asks one in its own small composer', :aggregate_failures do
    turn_on_kuestions

    visit "/hub/krew/#{krew.slug}"
    find('.home-kuestions__card--ask').click

    expect(page).to have_text('Only the Krew’s members see it and answer it.')
    expect(page).to have_no_text('Where does it go?')
    expect(page).to have_no_button('Next')
    first('textarea').fill_in(with: 'Which weekend for the harvest?')
    within('.compose-shell') { click_on 'Ask' }

    expect(page).to have_current_path("/hub/krew/#{krew.slug}")
    within('.krew-detail__kuestions') do
      expect(page).to have_css('.home-kuestions__card', text: 'Which weekend for the harvest?')
      # Kommons "Ask Question" (2026-11-22): Ask stays first, on the left.
      expect(page).to have_css('.space-grid__cell:first-child .home-kuestions__card--ask')
    end
    question = Question.find_by(title: 'Which weekend for the harvest?')
    expect(question.krew_id).to eq krew.id
    expect(question.status.krews).to eq [krew]
  end

  # Tal, 2026-11-09: the standard pop-up, every member sees the answers
  # whether they've answered or not, no Konnect, Next steps through the row.
  it 'opens one in the standard pop-up, with the answers already there', :aggregate_failures do
    turn_on_kuestions
    question = Question.create!(title: 'Who brings the generator?', created_by_account: asker, krew: krew, locked: true)
    Question.create!(title: 'Which weekend?', created_by_account: asker, krew: krew, locked: true)
    Answer.create!(question: question, account: asker, body: 'Not me')

    visit "/hub/krew/#{krew.slug}"
    within('.krew-detail__kuestions') { find('.home-kuestions__card', text: 'Who brings the generator?').click }

    within('.compose-shell') do
      expect(page).to have_css('.home-kuestion-dialog__q', text: 'Who brings the generator?')
      expect(page).to have_text('Not me')
      expect(page).to have_no_css('.attachment-section')
      fill_in 'Your answer', with: 'I will'
      click_on 'Answer'
      expect(page).to have_text('I will')
      click_on 'Next kuestion'
      expect(page).to have_css('.home-kuestion-dialog__q', text: 'Which weekend?')
    end
  end

  # Kommons "Kuestions" (2026-11-22): ‹ and › step back and on through
  # the row at any time, answered or not, round from the last to the first.
  it 'steps through the row with the arrows', :aggregate_failures do
    turn_on_kuestions
    Question.create!(title: 'Who brings the generator?', created_by_account: asker, krew: krew, locked: true)
    Question.create!(title: 'Which weekend?', created_by_account: asker, krew: krew, locked: true)

    visit "/hub/krew/#{krew.slug}"
    within('.krew-detail__kuestions') { find('.home-kuestions__card', text: 'Who brings the generator?').click }

    # The row is newest first, so this one is the second of two.
    within('.compose-shell') do
      expect(page).to have_text('2 of 2')
      within('.home-kuestion-dialog__stepper') { click_button 'Next' }
      expect(page).to have_css('.home-kuestion-dialog__q', text: 'Which weekend?')
      expect(page).to have_text('1 of 2')
      within('.home-kuestion-dialog__stepper') { click_button 'Previous' }
      expect(page).to have_css('.home-kuestion-dialog__q', text: 'Who brings the generator?')
      within('.home-kuestion-dialog__stepper') { click_button 'Previous' }
      expect(page).to have_css('.home-kuestion-dialog__q', text: 'Which weekend?')
    end
  end

  it 'lets the asker answer their own Kuestion' do
    turn_on_kuestions
    Question.create!(title: 'Who brings the generator?', created_by_account: bob.account, krew: krew, locked: true)

    visit "/hub/krew/#{krew.slug}"
    within('.krew-detail__kuestions') { find('.home-kuestions__card', text: 'Who brings the generator?').click }
    within('.compose-shell') do
      fill_in 'Your answer', with: 'Me, probably'
      click_on 'Answer'
    end

    expect(page).to have_css('.kuestions-reveal__row--mine', text: 'Me, probably')
  end

  it 'shows no section while Kuestions is off, even with Kuestions in it' do
    Question.create!(title: 'Who brings the generator?', created_by_account: asker, krew: krew, locked: true)

    visit "/hub/krew/#{krew.slug}"

    expect(page).to have_css('.konnected-squares')
    within('.konnected-squares') { expect(page).to have_no_button('Kuestions') }
    expect(page).to have_no_css('.krew-detail__kuestions')
  end

  # Tal, 2026-11-08: whoever asked a Kuestion can delete it.
  it 'deletes a Kuestion you asked, after asking first', :aggregate_failures do
    turn_on_kuestions
    Question.create!(title: 'Who brings the generator?', created_by_account: bob.account, krew: krew, locked: true)

    visit "/hub/krew/#{krew.slug}"
    within('.krew-detail__kuestions') { find('.home-kuestions__card', text: 'Who brings the generator?').click }
    # A red pill in the bottom bar, beside Cancel (Tal, 2026-11-23).
    within('.compose-shell__footer') { find('.korner-pill--destructive[aria-label="Delete Kuestion"]', text: 'Delete').click }
    within('.confirm-dialog__panel') { click_on 'Delete' }

    within('.krew-detail__kuestions') { expect(page).to have_no_css('.home-kuestions__card', text: 'Who brings the generator?') }
    expect(Question.find_by(title: 'Who brings the generator?')).to be_nil
  end
end
