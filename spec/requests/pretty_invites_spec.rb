# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Pretty invites' do
  let(:user) { Fabricate(:user) }
  let(:username) { user.account.username }
  let(:invite) { Fabricate(:invite, user: user, max_uses: nil, expires_at: nil) }

  it 'redirects the member\'s own link to sign-up' do
    get "/@#{username}/invite/#{invite.code}"

    expect(response).to redirect_to("/invite/#{invite.code}")
  end

  it 'opens nothing from a username alone, and makes no invite' do
    expect { get "/@#{username}/invite" }.to_not change(Invite, :count)

    expect(response.location.to_s).to_not include('/invite/')
  end

  it 'refuses a code that belongs to someone else' do
    other = Fabricate(:invite)

    get "/@#{username}/invite/#{other.code}"

    expect(response).to have_http_status(404)
  end

  it 'refuses an expired code' do
    invite.update!(expires_at: 1.day.ago)

    get "/@#{username}/invite/#{invite.code}"

    expect(response).to have_http_status(404)
  end

  describe 'GET /api/v1/invites/personal' do
    let(:token) { Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: 'read') }

    it 'hands out the link with the code in it' do
      get '/api/v1/invites/personal', headers: { 'Authorization' => "Bearer #{token.token}" }

      code = response.parsed_body[:code]
      expect(response.parsed_body[:url]).to end_with("/@#{username}/invite/#{code}")
    end
  end
end
