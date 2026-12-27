# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'POST /api/v1/accounts/:id/nudge' do
  let(:sender_user) { Fabricate(:user) }
  let(:sender) { sender_user.account }
  let(:other) { Fabricate(:user).account }
  let(:token) { Fabricate(:accessible_access_token, resource_owner_id: sender_user.id, scopes: 'read write') }
  let(:headers) { { 'Authorization' => "Bearer #{token.token}" } }

  def nudges_to(account)
    Notification.where(account: account, type: 'nudge', from_account: sender)
  end

  it 'nudges a Mate' do
    sender.follow!(other)
    other.follow!(sender)

    post "/api/v1/accounts/#{other.id}/nudge", headers: headers, params: { text: 'hello' }

    expect(response).to have_http_status(200)
    expect(nudges_to(other).count).to eq 1
  end

  it 'refuses someone who is not a Mate, and sends nothing' do
    sender.follow!(other)

    post "/api/v1/accounts/#{other.id}/nudge", headers: headers, params: { text: 'hello stranger' }

    expect(response).to have_http_status(403)
    expect(nudges_to(other)).to be_empty
  end
end
