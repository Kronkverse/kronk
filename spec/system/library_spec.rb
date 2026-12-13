# frozen_string_literal: true

require 'rails_helper'

# docs/spaces/library.md, Where you see it: who reflected shows as faces,
# on a book's tile and on its page, never as a count.
RSpec.describe 'Library', :inline_jobs, :js, :streaming do
  include ProfileStories

  let(:email)               { 'test@example.com' }
  let(:password)            { 'password' }
  let(:confirmed_at)        { Time.zone.now }
  let(:finished_onboarding) { true }
  let(:book)                { LibraryBook.find_or_make!(title: 'Kindred', author: 'Octavia E. Butler') }
  let(:sam)                 { Fabricate(:account, username: 'sam', display_name: 'Sam Rivers') }

  before do
    as_a_logged_in_user
    # Default avatars on the test domain don't answer.
    ignore_js_error(/Failed to load resource: the server responded with a status of 404/)
    reflection = LibraryReflection.create!(book: book, account: sam, body: 'Dana and Rufus.')
    Library::PublishReflection.new(reflection, visibility: 'public').call
  end

  it 'shows who reflected as faces, and the name on a tap on the book page' do
    visit '/hub/library'

    within('.space-card', text: 'Kindred') do
      expect(page).to have_css('.people-row img[alt="Sam Rivers"]')
      expect(page).to have_no_content('reflection')
    end

    visit "/hub/library/#{book.id}"

    within('.korner-detail__meta') do
      expect(page).to have_no_content('reflection')
      find('button[aria-label="Sam Rivers"]').click
      expect(page).to have_css('.people-row__name', text: 'Sam Rivers', visible: :visible)
    end
  end
end
