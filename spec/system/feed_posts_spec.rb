# frozen_string_literal: true

require 'rails_helper'

# docs/spaces/feed.md: a korner post on its own page, and commenting under a post.
RSpec.describe 'Feed posts', :inline_jobs, :js, :streaming do
  include ProfileStories

  let(:email)               { 'test@example.com' }
  let(:password)            { 'password' }
  let(:confirmed_at)        { Time.zone.now }
  let(:finished_onboarding) { true }
  let(:listing)             { Listing.create!(account: bob.account, title: 'Red bike', category: 'goods', state: 'live') }

  before do
    as_a_logged_in_user
    Wachuneed::PublishListing.new(listing).call
  end

  it 'draws a korner post as its card on the post page, as the feed does' do
    visit "/@#{bob.account.username}/#{listing.reload.status_id}"

    within('.status__wrapper') do
      expect(page).to have_css('.status-wachuneed-card', text: 'Red bike')
      expect(page).to have_no_css('.status__content')
    end
  end

  describe 'a comment\'s own address' do
    let(:post)    { PostStatusService.new.call(bob.account, text: 'Who has a ladder?') }
    let(:comment) { PostStatusService.new.call(bob.account, text: 'Mine is bent', thread: post) }
    let(:answer)  { PostStatusService.new.call(bob.account, text: 'Mine is fine', thread: comment) }

    # A comment's avatar is the default one on the test domain, which doesn't answer.
    before { ignore_js_error(/Failed to load resource: the server responded with a status of 404/) }

    it 'opens the post it was on, with the comment picked out' do
      visit "/@#{bob.account.username}/#{comment.id}"

      expect(page).to have_current_path("/@#{bob.account.username}/#{post.id}?comment=#{comment.id}")
      within('.status__wrapper') { expect(page).to have_content('Who has a ladder?') }
      expect(page).to have_css('.status-replies__item--highlighted', text: 'Mine is bent')
    end

    it 'opens a comment on a comment with its branch open' do
      visit "/@#{bob.account.username}/#{answer.id}"

      expect(page).to have_current_path("/@#{bob.account.username}/#{post.id}?comment=#{answer.id}")
      expect(page).to have_css('.status-replies__item--highlighted', text: 'Mine is fine')
    end

    it 'says so when the post is gone, and shows no comment' do
      comment
      post.discard

      visit "/@#{bob.account.username}/#{comment.id}"

      expect(page).to have_content('The post this comment was on is gone.')
      expect(page).to have_no_content('Mine is bent')
    end
  end

  # Kommons "Edit comment" (Tal, 2026-12-21): your own comment has a ⋯ menu.
  describe 'your own comment' do
    let(:post)    { PostStatusService.new.call(bob.account, text: 'Who has a ladder?') }
    let(:comment) { PostStatusService.new.call(bob.account, text: 'Mine is bent', thread: post) }
    let(:sam)     { Fabricate(:account, username: 'sam', display_name: 'Sam') }

    before { ignore_js_error(/Failed to load resource: the server responded with a status of 404/) }

    def comment_menu(text, pick)
      within('.status-replies__item', text: text) { click_on 'Comment options' }
      find('.privacy-dropdown__option', text: pick).click
    end

    it 'is edited in place, and only yours has the menu', :aggregate_failures do
      comment
      PostStatusService.new.call(sam, text: 'Borrow mine', thread: post)
      visit "/@#{bob.account.username}/#{post.id}"

      within('.status-replies__item', text: 'Borrow mine') { expect(page).to have_no_button('Comment options') }
      comment_menu('Mine is bent', 'Edit')
      within('.status-replies__item__edit') do
        find('textarea').set('Mine is fixed now')
        click_on 'Save'
      end

      expect(page).to have_css('.status-replies__item__text', text: 'Mine is fixed now')
      expect(page).to have_css('.status-replies__item__edited', text: 'edited')
      expect(comment.reload.text).to eq 'Mine is fixed now'
    end

    it 'is deleted after asking when nobody has replied', :aggregate_failures do
      comment
      visit "/@#{bob.account.username}/#{post.id}"

      comment_menu('Mine is bent', 'Delete')
      within('.confirm-dialog__panel') { click_on 'Delete' }

      expect(page).to have_no_css('.status-replies__item', text: 'Mine is bent')
      expect(Status.find_by(id: comment.id)).to be_nil
    end

    it 'stays as removed when it has replies, which keep their place', :aggregate_failures do
      PostStatusService.new.call(sam, text: 'Mine is fine', thread: comment)
      visit "/@#{bob.account.username}/#{post.id}"

      comment_menu('Mine is bent', 'Delete')
      within('.confirm-dialog__panel') do
        expect(page).to have_content('It will show as removed, and the replies to it stay where they are.')
        click_on 'Delete'
      end

      expect(page).to have_css('.status-replies__item__text--removed', text: 'This comment has been removed')
      expect(page).to have_no_content('Mine is bent')
      within('.status-replies__item', text: 'This comment has been removed') do
        expect(page).to have_no_button('Comment options')
        click_on '1 reply'
        expect(page).to have_css('.status-replies__item', text: 'Mine is fine')
      end
      expect(comment.reload).to have_attributes(text: '', comment_removed_at: be_present)
    end
  end

  it 'posts a comment as written, without tagging the person answered' do
    # The home feed asks the Huddle server how full the room is; there is none here.
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    visit '/home'

    within('.status-wachuneed-card') { expect(page).to have_content('Red bike') }
    fill_in 'Write a reply...', with: 'Still going?'
    find('textarea[placeholder="Write a reply..."]').send_keys(:enter)

    expect(page).to have_css('.status-replies__item', text: 'Still going?')
    expect(Status.where(in_reply_to_id: listing.reload.status_id).pick(:text)).to eq 'Still going?'
  end

  # Who is tagged in a photo shows as faces only; a tap names them (Tal, 2026-12-13).
  describe 'people tagged in a photo' do
    let(:sam)    { Fabricate(:account, username: 'sam', display_name: 'Sam Rivers') }
    let(:media)  { Fabricate(:media_attachment, account: bob.account) }
    let(:status) { Fabricate(:status, account: bob.account, text: 'At the lake', media_attachments: [media]) }

    before do
      ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
      MediaTag.create!(media_attachment: media, account: sam, created_by_account: bob.account, x: 0.5, y: 0.5)
      MediaTag.create!(media_attachment: media, account: bob.account, created_by_account: bob.account, x: 0.2, y: 0.2)
    end

    it 'shows their faces under the post, and the name on a tap' do
      visit "/@#{bob.account.username}/#{status.id}"

      within('.status__media-tags') do
        expect(page).to have_no_content('With:')
        expect(page).to have_no_content('Sam Rivers')

        find('button[aria-label="Sam Rivers"]').click

        expect(page).to have_css('.people-row__name', text: 'Sam Rivers', visible: :visible)
      end
    end

    it 'shows the faces in the photo viewer too, with your own tag\'s x' do
      visit "/@#{bob.account.username}/#{status.id}"
      find('.media-gallery__item-thumbnail').click

      within('.media-modal__tagged-names') do
        expect(page).to have_css('button[aria-label="Sam Rivers"]')
        expect(page).to have_no_content('With:')

        find('.media-modal__untag-btn').click
      end

      wait_until { !MediaTag.exists?(media_attachment: media, account: bob.account) }
      expect(MediaTag.where(media_attachment: media).pluck(:account_id)).to eq [sam.id]
    end
  end

  # The draft used to outlive a composer emptied by hand, and came back,
  # attachments and reply target included, the next time it opened.
  it 'forgets the saved draft once the composer is emptied' do
    visit '/publish'

    box = find('textarea.autosuggest-textarea__textarea')
    box.fill_in with: 'Half a thought'
    wait_until { Draft.exists?(account: bob.account) }

    box.fill_in with: ''
    wait_until { !Draft.exists?(account: bob.account) }

    expect(Draft.where(account: bob.account)).to be_empty
  end

  def wait_until(seconds = 10)
    deadline = Time.zone.now + seconds
    sleep 0.2 until yield || Time.zone.now > deadline
    expect(yield).to be_truthy
  end
end
