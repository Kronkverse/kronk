# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Placing a proposal on the Plan' do
  let(:dev)      { Fabricate(:user) }
  let(:token)    { Fabricate(:accessible_access_token, resource_owner_id: dev.id, scopes: 'read write') }
  let(:headers)  { { 'Authorization' => "Bearer #{token.token}" } }
  let(:proposer) { Fabricate(:account) }
  let(:proposal) do
    Proposal.create!(title: 'Build the thing', body: 'It would help.', created_by_account_id: proposer.id)
  end

  it 'starts a claimed proposal in now' do
    post "/api/v1/proposals/#{proposal.id}/claim", headers: headers

    expect(response.parsed_body).to include('horizon' => 'now', 'horizon_note' => nil)
  end

  it 'lets the claimant move it to later with a reason' do
    Kronk::ProposalStates.claim!(proposal, by: dev.account)

    post "/api/v1/proposals/#{proposal.id}/place", headers: headers, params: { horizon: 'later', note: 'big job' }

    expect(response).to have_http_status(200)
    expect(response.parsed_body).to include('horizon' => 'later', 'horizon_note' => 'big job')
  end

  it 'lets someone who joined mark it ongoing' do
    Kronk::ProposalStates.claim!(proposal, by: Fabricate(:account))
    Kronk::ProposalStates.join!(proposal, by: dev.account)

    post "/api/v1/proposals/#{proposal.id}/place", headers: headers, params: { horizon: 'ongoing' }

    expect(response.parsed_body).to include('horizon' => 'ongoing')
  end

  it 'drops the reason when it comes back to now' do
    Kronk::ProposalStates.claim!(proposal, by: dev.account)
    Kronk::ProposalStates.place!(proposal, by: dev.account, horizon: 'later', note: 'big job')

    post "/api/v1/proposals/#{proposal.id}/place", headers: headers, params: { horizon: 'now', note: 'big job' }

    expect(response.parsed_body).to include('horizon' => 'now', 'horizon_note' => nil)
  end

  it 'refuses anyone not building it' do
    Kronk::ProposalStates.claim!(proposal, by: Fabricate(:account))

    post "/api/v1/proposals/#{proposal.id}/place", headers: headers, params: { horizon: 'later' }

    expect(response).to have_http_status(403)
  end

  it 'refuses an unclaimed proposal and an unknown horizon' do
    post "/api/v1/proposals/#{proposal.id}/place", headers: headers, params: { horizon: 'later' }
    expect(response).to have_http_status(422)

    Kronk::ProposalStates.claim!(proposal, by: dev.account)
    post "/api/v1/proposals/#{proposal.id}/place", headers: headers, params: { horizon: 'someday' }
    expect(response).to have_http_status(422)
  end

  it 'clears the place when it is unclaimed' do
    Kronk::ProposalStates.claim!(proposal, by: dev.account)
    Kronk::ProposalStates.place!(proposal, by: dev.account, horizon: 'later', note: 'big job')

    post "/api/v1/proposals/#{proposal.id}/unclaim", headers: headers

    expect(response.parsed_body).to include('status' => 'open', 'horizon' => nil, 'horizon_note' => nil)
  end
end
