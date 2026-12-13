# frozen_string_literal: true

require 'rails_helper'

# docs/spaces/kommons.md: choosing what a proposal is about.
RSpec.describe 'Kommons', :inline_jobs, :js, :streaming do
  include ProfileStories

  let(:email)               { 'test@example.com' }
  let(:password)            { 'password' }
  let(:confirmed_at)        { Time.zone.now }
  let(:finished_onboarding) { true }

  before { as_a_logged_in_user }

  it 'finds Kommons and the floating menu when choosing the page a proposal is about' do
    visit '/hub/kommons/pick'

    fill_in 'Search for a page…', with: 'kommons'
    expect(page).to have_css('.propose-picker__result', text: 'Proposals')

    fill_in 'Search for a page…', with: 'floating'
    find('.propose-picker__result', text: 'Floating menu').click

    # The composer opens over the picker, about the page chosen.
    expect(page).to have_css('.compose-shell', text: 'Floating menu')
    expect(page).to have_current_path('/hub/kommons/pick')
  end

  # Everyone starts tuned out of Kommons; that is about the feed, not the way in.
  it 'stays in the sidebar for someone tuned out of it' do
    expect(bob.account.tuned_in_to?('kommons')).to be(false)

    visit '/hub/rose'

    expect(page).to have_css('.korner-sidebar a[href="/hub/kommons"]')
  end

  it 'goes back from a proposal to the list it was opened from' do
    Fabricate(:proposal, created_by_account: bob.account, title: 'Longer days')

    visit '/hub/kommons/open'
    find('.kommons-proposal', text: 'Longer days').click
    expect(page).to have_css('.kommons-detail', text: 'Longer days')

    find('.space-badge').click

    expect(page).to have_current_path('/hub/kommons/open')
  end

  it 'returns to the space a proposal was made from' do
    visit '/hub/rose'

    find('.kronk-menu__trigger').click
    click_on 'Propose a change'
    # A title and what should change: there is no summary box.
    expect(page).to have_no_field('One line that sums it up')
    fill_in 'A short, clear title', with: 'More roses'
    fill_in 'What should change, and why?', with: 'One a day is not enough.'
    click_on 'Open it'

    expect(page).to have_current_path('/hub/rose')
    expect(page).to have_content('Your proposal is open')
    expect(Proposal.find_by(title: 'More roses')).to be_present
  end

  it 'lays the home out as the Plan: now, next, proposed, and later folded away' do
    dev = Fabricate(:account)
    { 'Longer days' => 'now', 'Shorter nights' => 'next', 'A new moon' => 'later', 'A kinder About' => 'ongoing' }.each do |title, horizon|
      proposal = Fabricate(:proposal, created_by_account: bob.account, title: title)
      Kronk::ProposalStates.claim!(proposal, by: dev)
      Kronk::ProposalStates.place!(proposal, by: dev, horizon: horizon, note: 'big job')
    end
    Fabricate(:proposal, created_by_account: bob.account, title: 'Warmer tea')

    page.current_window.resize_to(390, 800)
    visit '/hub/kommons'

    expect(page).to have_css('.kommons-plan section:nth-child(1)', text: /Direction.*A kinder About/mi)
    expect(page).to have_css('.kommons-plan section', text: /Now.*Longer days/mi)
    expect(page).to have_css('.kommons-plan section', text: /Next.*Shorter nights/mi)
    expect(page).to have_css('.kommons-plan section', text: /Proposed.*Warmer tea/mi)
    expect(page).to have_no_css('.kommons-proposal', text: 'A new moon', visible: :visible)

    find('.kommons-plan__folded summary', text: /Later/i).click
    expect(page).to have_css('.kommons-plan__folded .kommons-proposal', text: 'A new moon')
    expect(page).to have_css('.kommons-proposal', text: 'big job')
  end

  it 'says how far a build has got, and lists what each release shipped' do
    building = Fabricate(:proposal, created_by_account: bob.account, title: 'Longer days')
    Kronk::ProposalStates.claim!(building, by: Fabricate(:account))
    ProposalPullRequest.create!(proposal: building, number: 7, title: 'Longer days', stage: :merged)
    shipped = Fabricate(:proposal, created_by_account: bob.account, title: 'Warmer tea', status: :closed)
    allow(YAML).to receive(:safe_load_file).and_call_original
    allow(YAML).to receive(:safe_load_file).with(Api::V1::Kommons::ShippedController::SHIPPED).and_return('2.1.18' => [shipped.id.to_s])

    page.current_window.resize_to(390, 800)
    visit '/hub/kommons'

    expect(page).to have_css('.kommons-proposal', text: /Longer days.*Built, being tried out/m)
    find('.kommons-plan__folded summary', text: /Shipped/i).click
    expect(page).to have_css('.kommons-plan__release', text: /2\.1\.18.*Warmer tea/m)
  end

  it 'reads as a timeline on a wide screen: Shipped, Now, Next and Later side by side, all open' do
    dev = Fabricate(:account)
    { 'Longer days' => 'now', 'A new moon' => 'later', 'A kinder About' => 'ongoing' }.each do |title, horizon|
      proposal = Fabricate(:proposal, created_by_account: bob.account, title: title)
      Kronk::ProposalStates.claim!(proposal, by: dev)
      Kronk::ProposalStates.place!(proposal, by: dev, horizon: horizon, note: 'big job')
    end
    Fabricate(:proposal, created_by_account: bob.account, title: 'Warmer tea')
    shipped = Fabricate(:proposal, created_by_account: bob.account, title: 'Brighter mornings', status: :closed)
    allow(YAML).to receive(:safe_load_file).and_call_original
    allow(YAML).to receive(:safe_load_file).with(Api::V1::Kommons::ShippedController::SHIPPED).and_return('2.1.18' => [shipped.id.to_s])

    page.current_window.resize_to(1440, 900)
    visit '/hub/kommons'

    within('.kommons-plan__timeline') do
      expect(page).to have_css('section:nth-child(1)', text: /Shipped.*2\.1\.18.*Brighter mornings/mi)
      expect(page).to have_css('section:nth-child(2)', text: /Now.*Longer days/mi)
      expect(page).to have_css('section:nth-child(3)', text: /\ANext\z/i)
      expect(page).to have_css('section:nth-child(4)', text: /Later.*A new moon.*big job/mi)
    end
    expect(page).to have_no_css('.kommons-plan__folded')
      .and have_css('.kommons-plan > .kommons-plan__ongoing', text: 'A kinder About')
      .and have_css('.kommons-plan > .kommons-plan__proposed', text: 'Warmer tea')
  end

  it 'lands on the list of proposals, with the tree a face of its own' do
    Fabricate(:proposal, created_by_account: bob.account, title: 'Longer days')

    visit '/hub/kommons'
    expect(page).to have_css('.kommons-proposal', text: 'Longer days')

    visit '/hub/kommons/directory'
    expect(page).to have_css('.kommons-lattice')
    expect(page).to have_no_css('.kommons-proposal')
  end

  it 'offers a proposal about Kommons itself from the Ж menu' do
    visit '/hub/kommons'

    find('.kronk-menu__trigger').click
    click_on 'Propose a change'

    expect(page).to have_css('.compose-shell', text: 'Propose a change to Proposals')
    expect(page).to have_current_path('/hub/kommons')
  end

  # Kommons "Proposer Composer" (decisions.md, 2026-10-29): the composer
  # opens over the page you are on, and cancelling leaves you there.
  it 'opens the composer over the page you are on, and cancelling stays there' do
    visit '/hub/rose'
    expect(page).to have_css('.kronk-menu__trigger')

    find('.kronk-menu__trigger').click
    click_on 'Propose a change'

    expect(page).to have_css('.compose-shell')
    expect(page).to have_current_path('/hub/rose')

    within('.compose-shell') { click_on 'Cancel' }

    expect(page).to have_no_css('.compose-shell')
    expect(page).to have_current_path('/hub/rose')
  end

  # Kommons "'Konnect' Button" (decisions.md, 2026-10-29): a proposal is
  # Konnected from its page, so its composer has no Konnect row.
  it 'has no Konnect row in the proposal composer' do
    visit '/hub/kommons/composer'

    expect(page).to have_css('.compose-shell', text: 'Open a Proposal')
    expect(page).to have_no_css('.compose-shell .konnect-row')
    # Nor Steps (Kommons "Proposer Composer", 2026-11-12).
    expect(page).to have_no_button('+ Add step')
  end

  it 'proposes a new korner from the Hub without leaving it' do
    visit '/hub'

    find('.hub-page__tile--propose .hub-page__tile-link').click

    expect(page).to have_css('.compose-shell', text: 'Propose a new Korner')
    expect(page).to have_current_path('/hub')

    find('.compose-shell__close').click

    expect(page).to have_no_css('.compose-shell')
    expect(page).to have_current_path('/hub')
  end

  it 'claims an open proposal from its tile, and joins one somebody else has claimed' do
    mine = Fabricate(:proposal, created_by_account: Fabricate(:account), title: 'Longer days')
    theirs = Fabricate(:proposal, created_by_account: Fabricate(:account), title: 'Shorter nights')
    Kronk::ProposalStates.claim!(theirs, by: Fabricate(:account, username: 'pargo'))

    visit '/hub/kommons/open'

    # Once you are on a proposal its tile has nothing left to offer, so the
    # button goes.
    # The buttons are part of the card, along its bottom edge.
    expect(page).to have_css('.kommons-proposal-closable > .kommons-proposal-closable__actions button', text: 'Claim')
    within('.kommons-proposal-closable', text: 'Longer days') { click_on 'Claim' }
    expect(page).to have_content("@#{bob.account.username} is building this")

    within('.kommons-proposal-closable', text: 'Shorter nights') { click_on 'Join' }
    expect(page).to have_content('@pargo and 1 other are building this')

    expect(page).to have_no_button('Claim')
    expect(page).to have_no_button('Join')

    expect(mine.reload.claimed_by_account).to eq(bob.account)
    expect(theirs.reload.joined_accounts).to eq([bob.account])
  end

  it 'closes your own actioned proposal from its tile on the board' do
    proposal = Fabricate(:proposal, created_by_account: bob.account, title: 'Longer days', status: :actioned)

    visit '/hub/kommons/open'
    expect(page).to have_css('.kommons-proposal', text: 'Longer days')
    click_on 'Close proposal'

    expect(page).to have_css('.kommons-proposal--closed', text: 'Longer days')
    expect(page).to have_no_button('Close proposal')
    expect(proposal.reload).to be_closed
  end

  # Tal, 2026-11-12: proposals have no steps; old ones don't show theirs.
  it "shows a proposal's page without its old steps" do
    proposal = Fabricate(:proposal, created_by_account: bob.account, title: 'Longer days')
    proposal.tasks.create!(title: 'Measure the sun')

    visit "/hub/kommons/p/#{proposal.id}"

    expect(page).to have_css('h1, h2', text: 'Longer days')
    expect(page).to have_no_text('Measure the sun')
  end

  # Kommons "Add share function to proposals": share one to your feed with a
  # note, from the Ж menu on its page.
  it 'shares a proposal to the feed with a note, from the Ж menu on its page' do
    proposal = Fabricate(:proposal, created_by_account: Fabricate(:account), title: 'Longer days')
    # The post's link card is fetched from Kronk's own page (inline here).
    stub_request(:get, %r{/hub/kommons/p/#{proposal.id}}).to_return(status: 200, body: '<html></html>')

    visit "/hub/kommons/p/#{proposal.id}"
    expect(page).to have_css('h1, h2', text: 'Longer days')
    find('.kronk-menu__trigger').click
    click_on 'Share to feed'
    fill_in 'Say why it matters (optional)', with: 'Back this one'
    within('.compose-shell') { click_on 'Share' }

    expect(page).to have_text('Shared to your feed')
    expect(page).to have_no_css('.compose-shell')
    expect(bob.account.statuses.last.text).to start_with('Back this one').and include("/hub/kommons/p/#{proposal.id}")
  end
end
