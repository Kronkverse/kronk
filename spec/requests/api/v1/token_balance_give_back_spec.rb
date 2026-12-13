# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Giving Koin back' do
  let(:user)    { Fabricate(:user) }
  let(:token)   { Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: 'read write') }
  let(:headers) { { 'Authorization' => "Bearer #{token.token}" } }

  it 'takes the Koin out of the balance and answers with the wallet' do
    post '/api/v1/token_balance/give_back', headers: headers, params: { amount: 4 }

    expect(response).to have_http_status(200)
    expect(response.parsed_body).to include('available' => 6, 'accruing' => 0.0)
    expect(TokenTransaction.given_back.sole).to have_attributes(account_id: user.account.id, amount: -4)
  end

  it 'refuses more than is available, and nothing' do
    post '/api/v1/token_balance/give_back', headers: headers, params: { amount: 11 }
    expect(response).to have_http_status(422)

    post '/api/v1/token_balance/give_back', headers: headers, params: { amount: 0 }
    expect(response).to have_http_status(422)

    expect(Kronk::Tokens.balance_of(user.account)).to eq(10)
  end
end
