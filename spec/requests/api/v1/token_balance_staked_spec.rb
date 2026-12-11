# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Koin wallet: what counts as staked' do
  let(:user)     { Fabricate(:user) }
  let(:token)    { Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: 'read') }
  let(:headers)  { { 'Authorization' => "Bearer #{token.token}" } }
  let(:proposer) { Fabricate(:account) }

  it 'counts stakes on open proposals, not on ones already built' do
    waiting = Proposal.create!(title: 'Waiting', body: 'Please.', created_by_account_id: proposer.id)
    built = Proposal.create!(title: 'Built', body: 'Please.', created_by_account_id: proposer.id)
    Kronk::Tokens.back!(user.account, waiting, 3)
    Kronk::Tokens.back!(user.account, built, 2)
    Kronk::ProposalStates.action!(built)

    get '/api/v1/token_balance', headers: headers

    expect(response.parsed_body).to include('available' => 7, 'staked' => 3, 'staked_seeds' => 1, 'total' => 10)
  end
end
