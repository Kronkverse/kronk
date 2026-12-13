# frozen_string_literal: true

require 'rails_helper'

# docs/spaces/wachuneed.md: a listing's photos, on its feed card and its page.
RSpec.describe 'Wachuneed', :inline_jobs, :js, :streaming do
  include ProfileStories

  let(:email)               { 'test@example.com' }
  let(:password)            { 'password' }
  let(:confirmed_at)        { Time.zone.now }
  let(:finished_onboarding) { true }

  before do
    as_a_logged_in_user
    # Fabricated uploads have no resized files on disk for the browser to fetch.
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
  end

  it 'says so properly when nothing is listed, and offers the way in' do
    visit '/hub/wachuneed'

    expect(page).to have_css('.empty-state__title', text: 'Nothing on offer yet')
    click_on 'List something'

    expect(page).to have_current_path('/hub/wachuneed/new')
  end

  it 'lands an old Desired link on the one page, and posts a wanted ad' do
    visit '/hub/wachuneed/desired'

    expect(page).to have_current_path('/hub/wachuneed')

    visit '/hub/wachuneed/new?kind=wanted'
    # A wanted ad asked for by name opens on Buy (Tal, 2026-12-11).
    within('.compose-shell') do
      expect(page).to have_content('What are you looking to buy?')
      click_on 'A job'
    end
    expect(page).to have_current_path('/hub/wachuneed/new?kind=wanted&looking=job')
    within('.compose-shell') do
      expect(page).to have_css('.compose-shell__label', text: 'Wanted ad')
      expect(page).to have_field('$')
      click_on 'Change what you are looking for'
    end
    expect(page).to have_current_path('/hub/wachuneed/new')
  end

  # + asks Buy or Sell first, then the same kinds either way (Tal,
  # 2026-12-11), names only (2026-12-13).
  it 'asks buy or sell first, then the same kinds on both sides' do
    visit '/hub/wachuneed/new'

    within('.compose-shell') do
      expect(page).to have_no_css('.wachuneed-offering-question')
      expect(page).to have_no_css('.wachuneed-offering-choice__hint')
      click_on 'Sell'
      expect(page).to have_content('What are you selling?')
      ['Something', 'Appointment', 'Service', 'Tickets', 'A job'].each { |name| expect(page).to have_button(name) }
      expect(page).to have_no_css('.wachuneed-offering-choice__hint')
      click_on 'Back to Buy or Sell'
      click_on 'Buy'
      expect(page).to have_content('What are you looking to buy?')
      ['Appointment', 'Service', 'Tickets', 'A job'].each { |name| expect(page).to have_button(name) }
      expect(page).to have_no_css('.wachuneed-offering-choice__hint')
      click_on 'Something'
    end
    expect(page).to have_current_path('/hub/wachuneed/new?kind=wanted&looking=thing')
    expect(page).to have_css('.compose-shell__label', text: 'Wanted ad')
  end

  # The listing composer is photos, name, description and price, nothing
  # else (decisions.md, 2026-11-08, "Simple listing composer").
  it 'posts a wanted ad from the composer overlay' do
    visit '/hub/wachuneed/new?kind=wanted'

    within('.compose-shell') { click_on 'Something' }
    within('.compose-shell') do
      expect(page).to have_css('.compose-shell__label', text: 'Wanted ad')
      # A thing asks nothing about where or when.
      expect(page).to have_no_field('Where')
      find('input[aria-label="Title"]').fill_in with: 'A ladder'
      find('textarea[aria-label="Description"]').fill_in with: 'Six rungs is plenty'
      select 'Up to', from: "What you'll pay"
      fill_in 'Amount (in AUD)', with: '40'
      click_on 'Publish listing'
    end

    expect(page).to have_current_path('/hub/wachuneed/mine')
    expect(Listing.last).to have_attributes(title: 'A ladder', description: 'Six rungs is plenty', kind: 'wanted', looking_for: 'thing', price_cents: 4000, price_type: 'up_to', booking: {})
    expect(page).to have_css('.space-card', text: 'Up to A$40.00')
  end

  # A job is its title, description and the money behind it (Tal,
  # 2026-11-26, Kommons "Wachuneed Composer").
  # Sell → A job: work on offer, on the same short composer as a wanted job
  # (Tal, 2026-12-11).
  it 'offers a job from Sell, marked for sale' do
    visit '/hub/wachuneed/new'

    within('.compose-shell') do
      click_on 'Sell'
      click_on 'A job'
      expect(page).to have_no_field('Where')
      find('input[aria-label="Title"]').fill_in with: 'Garden tidy-ups'
      fill_in '$', with: '80'
      click_on 'Publish listing'
    end

    expect(page).to have_css('.space-card', text: /for sale/i)
    expect(Listing.last).to have_attributes(kind: 'offer', offering: 'job', price_cents: 8_000, looking_for: nil)
  end

  it 'posts a job with just a title, description and amount' do
    visit '/hub/wachuneed/new?kind=wanted&looking=job'

    within('.compose-shell') do
      expect(page).to have_no_field("What you'll pay")
      expect(page).to have_no_field('For')
      expect(page).to have_no_field('Where')
      expect(page).to have_no_field('By when')
      expect(page).to have_no_field('How many people')
      find('input[aria-label="Title"]').fill_in with: 'A gardener'
      find('textarea[aria-label="Description"]').fill_in with: 'Weeding the back beds'
      fill_in '$', with: '120'
      expect(find('select[aria-label="What the amount is for"]').value).to eq 'whole'
      click_on 'Publish listing'
    end

    expect(page).to have_css('.space-card', text: 'A$120.00')
    expect(Listing.last).to have_attributes(price_cents: 12_000, price_type: 'fixed', price_unit: nil,
                                            looking_for: 'job', due_on: nil, spots: 1)

    click_on 'A gardener'
    expect(page).to have_css('.wachuneed-detail__price', text: 'Paying A$120.00')
    expect(page).to have_css('.wachuneed-detail__fact', text: 'A job')
  end

  # Tal, 2026-12-10: the amount's chip says what it is for.
  it 'posts a job at an hourly rate, and one or nearest offer' do
    visit '/hub/wachuneed/new?kind=wanted&looking=job'
    within('.compose-shell') do
      find('input[aria-label="Title"]').fill_in with: 'A gardener'
      find('textarea[aria-label="Description"]').fill_in with: 'Weeding the back beds'
      fill_in '$', with: '38'
      find('select[aria-label="What the amount is for"]').select '$/hr'
      click_on 'Publish listing'
    end
    expect(page).to have_css('.space-card', text: 'A$38.00 / hour')
    expect(Listing.last).to have_attributes(price_type: 'fixed', price_unit: 'hour')

    visit '/hub/wachuneed/new?kind=wanted&looking=job'
    within('.compose-shell') do
      find('input[aria-label="Title"]').fill_in with: 'A painter'
      find('textarea[aria-label="Description"]').fill_in with: 'The fence'
      fill_in '$', with: '300'
      find('select[aria-label="What the amount is for"]').select 'ONO'
      click_on 'Publish listing'
    end
    expect(page).to have_css('.space-card', text: 'A$300.00 ONO')
    expect(Listing.last).to have_attributes(price_type: 'ono', price_unit: nil, price_cents: 30_000)
  end

  it 'posts a wanted ad asking for quotes, with no amount' do
    visit '/hub/wachuneed/new?kind=wanted&looking=made'
    within('.compose-shell') do
      find('input[aria-label="Title"]').fill_in with: 'House plans'
      select 'Ask for quotes', from: "What you'll pay"
      expect(page).to have_no_field('Amount (in AUD)')
      click_on 'Publish listing'
    end

    expect(page).to have_css('.space-card', text: 'Quote')
    expect(Listing.last).to have_attributes(price_cents: nil, price_type: 'quote', price_unit: nil)
  end

  it 'posts an offering with just a name and price, and asks for nothing else' do
    visit '/hub/wachuneed/new'

    within('.compose-shell') do
      click_on 'Sell'
      click_on 'Something'
    end

    within('.compose-shell') do
      expect(page).to have_css('.compose-shell__label', text: 'New listing')
      expect(page).to have_no_css('.korner-pill')
      expect(page).to have_no_css('.konnect-row')
      expect(page).to have_field(placeholder: 'Title')
      expect(page).to have_field(placeholder: 'Description')
      ['Availability', 'How long', 'Section of your shop'].each { |label| expect(page).to have_no_field(label) }
      expect(page).to have_no_content('Variations')
      expect(page).to have_no_content('Options')

      find('input[aria-label="Title"]').fill_in with: 'Clay mug'
      fill_in 'Amount (in AUD)', with: '25'
      click_on 'Publish listing'
    end

    expect(page).to have_current_path('/hub/wachuneed/mine')
    expect(Listing.last).to have_attributes(title: 'Clay mug', kind: 'offer', category: 'goods', price_cents: 2500, availability: 'available')
  end

  it 'closes a new listing back to Wachuneed' do
    visit '/hub/wachuneed/new'

    within('.compose-shell') { click_on 'Cancel' }

    expect(page).to have_no_css('.compose-shell')
    expect(page).to have_current_path('/hub/wachuneed')
  end

  # Tal, 2026-11-26 (Kommons "'Filter'"): Shops, Acquire, Earn and Offerings,
  # each a row, with no Filter.
  it 'shows what is on offer, what is wanted and your own in rows of their own' do
    ana = Fabricate(:account, username: 'ana')
    Listing.create!(account: ana, title: 'Clay mug', category: 'creation', state: 'live')
    Listing.create!(account: ana, title: 'A ladder', category: 'goods', kind: 'wanted', state: 'live')
    Listing.create!(account: bob.account, title: 'Old bike', category: 'goods', state: 'live')

    visit '/hub/wachuneed'

    within('section[aria-label="Acquire"]') do
      expect(page).to have_css('.space-grid--row .space-card', text: 'Clay mug')
      expect(page).to have_no_css('.space-card', text: 'A ladder')
      expect(page).to have_no_css('.space-card', text: 'Old bike')
    end
    within('section[aria-label="Earn"]') do
      expect(page).to have_css('.space-card', text: 'A ladder')
      expect(page).to have_no_css('.space-card', text: 'Clay mug')
    end
    within('section[aria-label="Offerings"]') do
      expect(page).to have_css('.space-card', text: 'Old bike')
      expect(page).to have_no_css('.space-card', text: 'Clay mug')
    end
    expect(page).to have_no_field('Filter')
    # No shop yet, so no Shops row.
    expect(page).to have_no_css('section[aria-label="Shops"]')
  end

  it 'says on every tile what kind of listing it is, and Mine on your own' do
    ana = Fabricate(:account, username: 'ana')
    Listing.create!(account: ana, title: 'Clay mug', category: 'creation', state: 'live')
    Listing.create!(account: ana, title: 'A ladder', category: 'goods', kind: 'wanted', state: 'live')
    Listing.create!(account: bob.account, title: 'Old bike', category: 'goods', state: 'live')

    visit '/hub/wachuneed'

    expect(page).to have_css('.space-card__tag--wanted', text: /wanted/i, count: 1)
    expect(page).to have_css('.space-card__tag--offered', text: /for sale/i, count: 1)
    expect(page).to have_css('.space-card__tag--mine', text: /mine · for sale/i, count: 1)

    visit '/hub/wachuneed/mine'
    expect(page).to have_css('.space-card', text: 'Old bike')
    expect(page).to have_no_css('.space-card__tag--mine')
  end

  # docs/spaces/wachuneed.md, Answering a wanted ad.
  it 'answers a wanted ad with a price, and the poster sees the count' do
    ana = Fabricate(:account, username: 'ana')
    job = Listing.create!(account: ana, title: 'A gardener', category: 'service', kind: 'wanted', state: 'live',
                          looking_for: 'job', price_cents: 3800, price_currency: 'AUD', price_unit: 'hour')

    visit "/hub/wachuneed/listings/#{job.slug}"
    click_on 'I can do this'
    fill_in 'What you would do, and when', with: 'Ten years of veggie gardens, Saturdays'
    expect(page).to have_field('Your price an hour (in AUD)', with: '38.00')
    fill_in 'Your price an hour (in AUD)', with: '40'
    click_on 'Send'

    expect(page).to have_content('You will hear if they choose you.')
    expect(ListingOffer.last).to have_attributes(offerer: bob.account, amount_cents: 4000, state: 'pending')

    visit "/hub/wachuneed/listings/#{job.slug}"
    expect(page).to have_css('.wachuneed-detail__fact', text: '1 answer')
  end

  it 'lets the poster choose an answer on the ad, which takes it' do
    job = Listing.create!(account: bob.account, title: 'A gardener', category: 'service', kind: 'wanted', state: 'live',
                          looking_for: 'job', price_cents: 3800, price_currency: 'AUD', price_unit: 'hour')
    ListingOffer.pitch(job, offerer: Fabricate(:account, username: 'cal'), amount_cents: 4000, message: 'Ten years of veggie gardens').save!

    visit "/hub/wachuneed/listings/#{job.slug}"

    within('section[aria-label="Answers (1)"]') do
      expect(page).to have_content('A$40.00 / hour')
      expect(page).to have_content('Ten years of veggie gardens')
      click_on 'Choose'
      expect(page).to have_content(/chosen/i)
    end
    expect(job.reload.state).to eq 'reserved'
  end

  # Tal, 2026-11-16: Mine shows your jobs, what you sell and buy, and your shop.
  it 'lays out Mine: answers waiting on you, work you are doing, your wanted ads and what you sell' do
    ana = Fabricate(:account, username: 'ana')
    mine = Listing.create!(account: bob.account, title: 'Guitar lesson video', category: 'service', kind: 'wanted', state: 'live', looking_for: 'made')
    ListingOffer.pitch(mine, offerer: ana, amount_cents: 8000, message: 'I can film it this weekend').save!
    theirs = Listing.create!(account: ana, title: 'A gardener', category: 'service', kind: 'wanted', state: 'live', looking_for: 'job')
    ListingOffer.pitch(theirs, offerer: bob.account, message: 'Ten years of veggie gardens').tap(&:save!).accept!
    Listing.create!(account: bob.account, title: 'Clay mug', category: 'creation', state: 'live')

    visit '/hub/wachuneed/mine'

    within('section[aria-label="Waiting on you"]') { expect(page).to have_content('I can film it this weekend') }
    within('section[aria-label="Work you\'re doing"]') { expect(page).to have_content('A gardener') }
    within('section[aria-label="Your wanted ads"]') { expect(page).to have_css('.space-card', text: 'Guitar lesson video') }
    within('section[aria-label="Selling"]') { expect(page).to have_css('.space-card', text: 'Clay mug') }
    within('section[aria-label="My shop"]') { expect(page).to have_button('Open a shop') }
  end

  it 'carries chosen work through: delivered by whoever does it, done by the poster' do
    ana = Fabricate(:account, username: 'ana')
    theirs = Listing.create!(account: ana, title: 'A gardener', category: 'service', kind: 'wanted', state: 'live', looking_for: 'job')
    answer = ListingOffer.pitch(theirs, offerer: bob.account, message: 'Ten years of veggie gardens').tap(&:save!)
    answer.accept!

    visit '/hub/wachuneed/mine'
    within('section[aria-label="Work you\'re doing"]') do
      click_on 'Mark delivered'
      expect(page).to have_content(/delivered/i)
      expect(page).to have_no_button('Mark delivered')
    end
    expect(answer.reload.delivered_at).to be_present

    answer.complete!
    visit '/hub/wachuneed/mine'
    within('section[aria-label="Work you\'re doing"]') { expect(page).to have_content(/done/i) }
  end

  it 'takes the old section addresses to the new ones' do
    visit '/hub/wachuneed/wachugot'

    expect(page).to have_current_path('/hub/wachuneed/mine')
    expect(page).to have_css('.empty-state__title', text: "You haven't listed anything yet")
  end

  # docs/spaces/wachuneed.md, Shops.
  describe 'shops' do
    it 'opens a shop from Mine, with a Kollection, and lands on its page' do
      visit '/hub/wachuneed/mine'

      click_on 'Open a shop'
      fill_in 'Shop name', with: 'Bob Aromas'
      click_on 'Add a Kollection'
      fill_in 'Kollection name', with: 'Skin Care'
      click_on 'Open shop'

      expect(page).to have_current_path("/hub/wachuneed/shop/#{bob.account.username}")
      expect(page).to have_css('.korner-detail__title', text: 'Bob Aromas')
      expect(ListingShop.find_by(account: bob.account).sections.pluck(:name)).to eq ['Skin Care']
    end

    context 'with a stocked shop' do
      before do
        shop    = ListingShop.create!(account: bob.account, name: 'Bob Aromas')
        section = shop.sections.create!(name: 'Skin Care')
        Listing.create!(account: bob.account, title: 'Balm', category: 'goods', state: 'live', listing_shop_section: section)
        Listing.create!(account: bob.account, title: 'Loose candle', category: 'goods', state: 'live')
      end

      it 'shows the shop in the Shops row along the top and its listings under their sections' do
        visit '/hub/wachuneed'

        # A card, as in Shops, not a pill: wide, purple and tagged a shop,
        # so it never reads as one more listing (Tal, 2026-11-16).
        within('section[aria-label="Shops"]') do
          expect(page).to have_css('.space-grid--row.space-grid--wide .space-card--accent', text: '2 listings')
          expect(page).to have_css('.space-card__tag--shop', text: /shop/i)
          click_on 'Bob Aromas'
        end

        expect(page).to have_css('.korner-detail__title', text: 'Bob Aromas')
        expect(page).to have_content('2 listings')
        expect(page).to have_css('.wachuneed-shop__section-name', text: 'Skin Care')
        within('.wachuneed-shop__section', text: 'Skin Care') { expect(page).to have_content('Balm') }
        within('.wachuneed-shop__section', text: 'Everything else') { expect(page).to have_content('Loose candle') }
      end

      it 'opens the shop from the Shops row, and its front is the standard detail page with its sections to jump to' do
        visit '/hub/wachuneed'

        within('section[aria-label="Shops"]') { click_on 'Bob Aromas' }

        expect(page).to have_current_path("/hub/wachuneed/shop/#{bob.account.username}")
        expect(page).to have_css('.korner-detail__title', text: 'Bob Aromas')
        expect(page).to have_button('Skin Care (1)')
        # Your own shop: nobody to message, and Edit is on the Ж menu.
        expect(page).to have_no_button('Message the seller')
      end

      it 'shows your shop as a card under My shop on Mine, and + in the shop adds an item to it' do
        visit '/hub/wachuneed/mine'

        expect(page).to have_css('section[aria-label="My shop"] .space-card', text: 'Bob Aromas')
        expect(page).to have_no_button('See my shop')
        within('section[aria-label="My shop"]') { click_on 'Bob Aromas' }

        expect(page).to have_css('.korner-detail__title', text: 'Bob Aromas')
        find('.kronk-menu__trigger').click
        find('.kronk-menu__moon[title="Add an item"]').click

        expect(page).to have_css('.compose-shell')
        # What are you offering? first (Tal, 2026-11-09).
        within('.compose-shell') { click_on 'Something' }
        within('.compose-shell') { expect(page).to have_field('What is it called?') }
      end

      # Kommons "Kollections" (117522474156930637).
      it 'shows each Kollection as a row, and lets the owner move an item into one and add a Kollection' do
        visit "/hub/wachuneed/shop/#{bob.account.username}"

        expect(page).to have_css('.wachuneed-shop__section .space-grid--row', count: 2)
        within('.wachuneed-shop__section', text: 'Everything else') { expect(page).to have_content('Loose candle') }
        # The owner's tile at the end of each row.
        within('.wachuneed-shop__section', text: 'Skin Care') { expect(page).to have_link('Add an item') }

        click_on 'Arrange Kollections'
        find('select[aria-label="Kollection for Loose candle"]').select('Skin Care')

        within('.wachuneed-shop__section', text: 'Skin Care') { expect(page).to have_content('Loose candle') }
        expect(Listing.find_by(title: 'Loose candle').listing_shop_section.name).to eq 'Skin Care'

        click_on 'Add a Kollection'
        expect(page).to have_current_path('/hub/wachuneed/my-shop?kollection=new')
        expect(page).to have_field('Kollection name', count: 2)
      end

      it 'shows a visitor only the Kollections with something in them, with no owner controls' do
        ana  = Fabricate(:account, username: 'ana')
        shop = ListingShop.create!(account: ana, name: 'Ana Oils')
        oils = shop.sections.create!(name: 'Oils', position: 0)
        shop.sections.create!(name: 'Tinctures', position: 1)
        Listing.create!(account: ana, title: 'Rose oil', category: 'goods', state: 'live', listing_shop_section: oils)

        visit '/hub/wachuneed/shop/ana'

        expect(page).to have_css('.wachuneed-shop__section-name', text: 'Oils')
        expect(page).to have_no_css('.wachuneed-shop__section-name', text: 'Tinctures')
        expect(page).to have_no_link('Add an item')
        expect(page).to have_no_button('Arrange Kollections')
      end

      it 'leads from the Wachuneed shelf on the profile to the shop, not from under the profile header' do
        ListingShop.find_by(account: bob.account).update!(show_on_profile: true)
        Wachuneed::PublishListing.new(Listing.find_by(title: 'Balm')).call
        Fabricate(:profile_section, account: bob.account, settings: { 'render' => 'wachuneed_card', 'korner_slug' => 'wachuneed' })

        visit "/@#{bob.account.username}"

        within('.profile-shelves__shelf--drawn-wachuneed_card') { click_on 'Shop: Bob Aromas' }
        expect(page).to have_css('.korner-detail__title', text: 'Bob Aromas')
      end

      it 'leads from a listing to the shop, and an edit keeps the listing in its section' do
        listing = Listing.find_by(title: 'Balm')
        visit "/hub/wachuneed/listings/#{listing.id}"

        expect(page).to have_link('See everything from Bob Aromas')

        visit "/hub/wachuneed/listings/#{listing.id}/edit"
        find('input[aria-label="Title"]').fill_in with: 'Lip balm'
        expect(page).to have_no_field('Section of your shop')
        click_on 'Save changes'

        expect(page).to have_no_current_path(%r{/edit\z})
        expect(listing.reload).to have_attributes(title: 'Lip balm')
        expect(listing.listing_shop_section.name).to eq 'Skin Care'
      end
    end
  end

  # docs/spaces/wachuneed.md, The shop builder.
  describe 'the shop builder' do
    before { ListingShop.create!(account: bob.account, name: 'Bob Bottles') }

    it 'adds an item that comes in sizes and colours, priced by size, quietly' do
      visit '/hub/wachuneed/my-shop'
      click_on 'Add an item'
      within('.compose-shell') { click_on 'Something' }

      # The shop item composer, in the shared shell over the list.
      within('.compose-shell') do
        expect(page).to have_no_button('Buy')
        fill_in 'What is it called?', with: 'Water bottle'
        say_what_it_comes_in
        click_on 'Add item'
      end

      expect(page).to have_no_css('.compose-shell')
      expect(page).to have_current_path('/hub/wachuneed/my-shop')
      expect(page).to have_css('.wachuneed-shop-items__item', text: 'Water bottle')
      expect(page).to have_content('From A$25.00')

      bottle = Listing.find_by(title: 'Water bottle')
      expect(bottle).to have_attributes(ongoing: true, announced: false, status_id: nil, price_cents: 2500)
      expect(bottle.variants['axes'].pluck('name')).to eq %w(Size Colour)
      expect(bottle.variants['items'].find { |item| item['values'] == %w(1L Blue) })
        .to include('price_cents' => 3500, 'availability' => 'sold_out')
    end

    it 'adds one item after another, then changes one from the list' do
      visit '/hub/wachuneed/my-shop?item=new&offering=product'
      within('.compose-shell') do
        fill_in 'What is it called?', with: 'Lip balm'
        fill_in 'Price (in AUD)', with: '8'
        check 'Add another after this one'
        click_on 'Add item'

        expect(page).to have_content('Added Lip balm.')
        fill_in 'What is it called?', with: 'Hand cream'
        uncheck 'Add another after this one'
        click_on 'Add item'
      end

      expect(page).to have_css('.wachuneed-shop-items__item', count: 2)

      within('.wachuneed-shop-items__item', text: 'Lip balm') { click_on 'Edit' }
      within('.compose-shell') do
        expect(page).to have_field('What is it called?', with: 'Lip balm')
        fill_in 'Price (in AUD)', with: '9.5'
        click_on 'Save'
      end

      expect(page).to have_css('.wachuneed-shop-items__item', text: 'A$9.50')
      expect(Listing.find_by(title: 'Lip balm')).to have_attributes(price_cents: 950, ongoing: true, announced: false)
    end

    # Sizes then colours, priced by size, and the big blue one gone.
    def say_what_it_comes_in
      within('.wachuneed-variants-edit') do
        add_variation 'Size', %w(500ml 1L)
        add_variation 'Colour', %w(Red Blue)

        select 'By Size', from: 'Set prices for'
        find('input[aria-label="Price for 500ml (AUD)"]').fill_in with: '25'
        find('input[aria-label="Price for 1L (AUD)"]').fill_in with: '35'
        click_on 'Fill in'
        find('select[aria-label="Availability of 1L · Blue"]').select 'Sold out'
      end
    end

    # A variation is named by the seller, and its choices go in one at a time.
    def add_variation(name, choices)
      names = 'input[aria-label="Variation name"]'
      rows = all(names, minimum: 0).size
      click_on 'Add a variation'
      # `all` only waits when told how many to expect.
      all(names, count: rows + 1).last.fill_in with: name
      choices.each do |choice|
        find("input[aria-label=\"A choice of #{name}\"]").fill_in(with: choice).send_keys(:enter)
      end
    end

    it 'lets a buyer pick the kind and how many, and prices that' do
      seller = Fabricate(:account, username: 'ana')
      bottle = Listing.create!(
        account: seller, title: 'Water bottle', category: 'goods', state: 'live', ongoing: true,
        variants: {
          axes: [{ name: 'Size', values: %w(500ml 1L) }, { name: 'Colour', values: %w(Red Blue) }],
          items: [
            { values: %w(500ml Red), price_cents: 2500 }, { values: %w(500ml Blue), price_cents: 2500 },
            { values: %w(1L Red), price_cents: 3500 }, { values: %w(1L Blue), price_cents: 3500, availability: 'sold_out' }
          ],
        }
      )
      visit "/hub/wachuneed/listings/#{bottle.id}"

      find('.wachuneed-options__choice', text: '1L').click
      find('.wachuneed-options__choice', text: 'Red').click
      expect(page).to have_css('.wachuneed-detail__total', text: 'Total A$35.00')

      fill_in 'How many', with: '2'
      expect(page).to have_css('.wachuneed-detail__total', text: 'Total A$70.00')

      find('.wachuneed-options__choice', text: 'Blue').click
      expect(page).to have_css('.wachuneed-variants__state', text: 'Sold out')
    end
  end

  # docs/spaces/wachuneed.md, Options.
  describe 'options' do
    it 'lets a buyer choose, and adds it up' do
      seller  = Fabricate(:account, username: 'ana')
      listing = Listing.create!(account: seller, title: 'Massage', category: 'service', state: 'live', price_cents: 5000, price_currency: 'AUD',
                                options: [{ name: 'Length', choices: [{ label: '30 minutes' }, { label: '1 hour', extra_cents: 4000 }] }])
      visit "/hub/wachuneed/listings/#{listing.id}"

      within('.wachuneed-options') do
        expect(page).to have_css('.wachuneed-options__total', text: 'Total A$50.00')
        find('.wachuneed-options__choice', text: '1 hour').click
        expect(page).to have_css('.wachuneed-options__total', text: 'Total A$90.00')
      end
    end
  end

  # Tal, 2026-11-12: Message the poster opens the chat with the listing
  # attached, so the poster knows what it's about.
  it 'messages the poster about the listing', :aggregate_failures do
    seller  = Fabricate(:account, username: 'ana', display_name: 'Ana')
    listing = Listing.create!(account: seller, title: 'Garden chair', category: 'service', state: 'live',
                              price_cents: 2000, price_currency: 'AUD')
    visit "/hub/wachuneed/listings/#{listing.id}"
    click_on 'Message the poster'

    expect(page).to have_current_path(%r{\A/nudges/\d+\z})
    expect(page).to have_css('.nudges-composer__shared', text: 'Garden chair')
    find('.nudges-composer textarea').set('Is it still around?')
    find('.nudges-composer textarea').send_keys(:enter)

    expect(page).to have_no_css('.nudges-composer__shared')
    expect(page).to have_content('Is it still around?')
    expect(page).to have_css('.kronk-link-card', text: 'Garden chair')
    message = Nudges::ConversationMessage.last
    expect(message.body).to include('Is it still around?')
    expect(message.body).to include("/hub/wachuneed/listings/#{listing.slug || listing.id}")
  end

  # docs/spaces/wachuneed.md, Booking (Kommons "Goods & Services").
  describe 'booking' do
    it 'shows how a listing is booked on its page' do
      listing = Listing.create!(account: bob.account, title: 'Garden help', category: 'service', state: 'live',
                                booking: { template: 'job', parts: %w(time details), minutes: 120, ask: 'How big is the garden?',
                                           slots: [1.week.from_now.change(hour: 10).iso8601] })

      visit "/hub/wachuneed/listings/#{listing.id}"

      within('.wachuneed-booking-summary') do
        expect(page).to have_content('2 hours').or have_content('120 minutes')
        expect(page).to have_content('How big is the garden?')
        expect(page).to have_no_content('A from and a to')
      end
    end

    it 'books a free time with what is asked, for the seller to see in Requests' do
      ana   = Fabricate(:account, username: 'ana')
      start = 2.days.from_now.utc.change(hour: 10)
      listing = Listing.create!(account: ana, title: 'Reiki', category: 'service', state: 'live',
                                booking: { parts: %w(time details), minutes: 60, time_zone: 'UTC',
                                           slots: [start.iso8601], ask: 'Anything I should know?' })

      visit "/hub/wachuneed/listings/#{listing.id}"

      expect(page).to have_button('Book', disabled: true)
      within('.wachuneed-book__day-times') { find('.korner-pill').click }
      fill_in 'Anything I should know?', with: 'A sore shoulder'
      click_on 'Book'

      expect(page).to have_content('Booked. You will hear when they say yes.')
      expect(ListingOffer.last).to have_attributes(starts_at: start, ends_at: start + 1.hour, details: 'A sore shoulder', state: 'pending')
    end

    it 'lets the one who booked call an accepted booking off' do
      ana     = Fabricate(:account, username: 'ana')
      listing = Listing.create!(account: ana, title: 'Reiki', category: 'service', state: 'live',
                                booking: { parts: %w(time), minutes: 60 })
      ListingOffer.ask(listing, offerer: bob.account, starts_at: 3.days.from_now.utc.change(hour: 9)).tap(&:save!).accept!

      visit '/hub/wachuneed/mine'

      click_on 'Call it off'
      within('.confirm-dialog__panel') { click_on 'Call it off' }

      expect(page).to have_content('You called it off.')
      expect(ListingOffer.last.state).to eq 'cancelled'
    end

    it 'puts an accepted booking in Kalendar under Me, leading to the listing' do
      ana     = Fabricate(:account, username: 'ana', display_name: 'Ana')
      listing = Listing.create!(account: ana, title: 'Reiki', category: 'service', state: 'live',
                                booking: { parts: %w(time), minutes: 60 })
      ListingOffer.ask(listing, offerer: bob.account, starts_at: 3.days.from_now.utc.change(hour: 9)).tap(&:save!).accept!

      visit '/hub/kalendar/me'

      within('.kalendar-bookings') do
        expect(page).to have_content('Reiki with Ana')
        click_on 'Reiki'
      end
      expect(page).to have_current_path(%r{/hub/wachuneed/listings/})
    end

    it 'keeps how a listing is booked when it is edited' do
      booking = { 'template' => 'appointment', 'parts' => %w(time), 'minutes' => 60, 'hours' => [{ 'day' => 1, 'from' => '09:00', 'to' => '17:00' }] }
      listing = Listing.create!(account: bob.account, title: 'Reiki', category: 'service', state: 'live', booking: booking)

      visit "/hub/wachuneed/listings/#{listing.slug}/edit"
      find('input[aria-label="Title"]').fill_in with: 'Reiki, an hour'
      expect(page).to have_no_field('How long')
      click_on 'Save changes'

      expect(page).to have_no_current_path(%r{/edit\z})
      expect(listing.reload).to have_attributes(title: 'Reiki, an hour')
      expect(listing.booking).to include(booking)
    end
  end

  context 'with a listing that has two photos' do
    before do
      listing = Listing.create!(account: bob.account, title: 'Red bike', category: 'goods', state: 'live')
      2.times do |position|
        ListingPhoto.create!(listing: listing, position: position,
                             media_attachment: Fabricate(:media_attachment, account: bob.account, status: nil))
      end
      Wachuneed::PublishListing.new(listing).call
    end

    it 'gives the poster Edit listing in the Ж menu on the listing page' do
      visit "/hub/wachuneed/listings/#{Listing.last.id}"

      expect(page).to have_content('Red bike')
      find('.kronk-menu__trigger').click
      click_on 'Edit listing'

      expect(page).to have_current_path("/hub/wachuneed/listings/#{Listing.last.slug}/edit")
      expect(page).to have_field(with: 'Red bike')
    end

    it 'lets the poster take the listing down from the edit form' do
      listing = Listing.last
      visit "/hub/wachuneed/listings/#{listing.id}/edit"

      click_on 'Take down listing'
      within('.confirm-dialog__panel') { click_on 'Take it down' }

      expect(page).to have_current_path('/hub/wachuneed/mine')
      expect(listing.reload).to have_attributes(state: 'closed', status_id: nil)
    end

    it 'lets you look through them on the feed card without leaving the feed' do
      visit '/home'

      within('.status-wachuneed-card') do
        expect(page).to have_css('.listing-photos__photo', count: 2)
        expect(page).to have_css('.listing-photos__count', text: '1 / 2')

        find('.listing-photos__step--next').click

        expect(page).to have_css('.listing-photos__count', text: '2 / 2')
      end
      expect(page).to have_current_path('/home')
    end

    it 'opens the listing from the card, with the same photos' do
      visit '/home'

      find('.status-wachuneed-card .status-korner-card__title').click

      expect(page).to have_css('.wachuneed-detail__title', text: 'Red bike')
      expect(page).to have_css('.listing-photos--full .listing-photos__photo', count: 2)
    end
  end

  # docs/spaces/wachuneed.md, Brands.
  describe 'brands' do
    it 'proposes a brand from Proposed and lands on its page, waiting for backers' do
      visit '/hub/wachuneed/brands?show=proposed'

      expect(page).to have_css('.empty-state__title', text: 'Nothing waiting for backers')
      within('.empty-state') { click_on 'Propose a brand' }
      find('[aria-label="Name"]').set('Patagonia')
      find('input[placeholder="https://"]').set('https://www.patagonia.com')
      find('[aria-label="Why we back them"]').set('They repair what they sell.')
      click_on 'Propose', exact: true

      expect(page).to have_current_path(%r{\A/hub/wachuneed/brands/\d+\z})
      brand = WachuneedBrand.find_by!(name: 'Patagonia')
      expect(page).to have_current_path("/hub/wachuneed/brands/#{brand.id}")
      expect(page).to have_css('.wachuneed-brand__why', text: 'They repair what they sell.')
      expect(page).to have_text('1 of 3 backers')
      expect(brand.backers).to eq [bob.account]
    end

    it 'lists a brand once enough members back it, and opens it from the list' do
      brand = WachuneedBrand.create!(account: Fabricate(:account), name: 'Fairphone', url: 'https://www.fairphone.com', why: 'Phones you can fix.')
      brand.back!(Fabricate(:account))
      brand.back!(Fabricate(:account))

      visit '/hub/wachuneed/brands'

      click_on 'Fairphone'

      expect(page).to have_current_path("/hub/wachuneed/brands/#{brand.id}")
      expect(page).to have_css('.wachuneed-brand__why', text: 'Phones you can fix.')
      click_on 'Back this brand'

      expect(page).to have_text('4 backers')
      expect(brand.reload.backed_by?(bob.account)).to be true
    end
  end
end
