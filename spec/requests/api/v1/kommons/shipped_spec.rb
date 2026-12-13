# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Kommons shipped trail' do
  let(:user)    { Fabricate(:user) }
  let(:token)   { Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: 'read') }
  let(:headers) { { 'Authorization' => "Bearer #{token.token}" } }
  let(:first)   { Proposal.create!(title: 'Longer days', body: 'Please.', created_by_account_id: user.account.id) }
  let(:second)  { Proposal.create!(title: 'Shorter nights', body: 'Please.', created_by_account_id: user.account.id) }

  before do
    allow(YAML).to receive(:safe_load_file).and_call_original
    allow(YAML).to receive(:safe_load_file).with(Api::V1::Kommons::ShippedController::SHIPPED).and_return(
      '2.1.17' => [first.id.to_s, '1'],
      '2.1.18' => [second.id.to_s],
      '2.1.19' => ['2']
    )
  end

  it 'lists what each release took to main, newest first, leaving out ids that are not proposals here' do
    get '/api/v1/kommons/shipped', headers: headers

    expect(response).to have_http_status(200)
    expect(response.parsed_body).to eq(
      [
        { 'version' => '2.1.18', 'proposals' => [{ 'id' => second.id.to_s, 'title' => 'Shorter nights' }] },
        { 'version' => '2.1.17', 'proposals' => [{ 'id' => first.id.to_s, 'title' => 'Longer days' }] },
      ]
    )
  end

  it 'needs a signed-in member' do
    get '/api/v1/kommons/shipped'

    expect(response.status).to be_in([401, 422])
  end
end
