# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Kronk::GithubPulls do
  let(:account)  { Fabricate(:account) }
  let(:proposal) { Proposal.create!(title: 'Add a thing', body: 'It would help.', created_by_account_id: account.id) }
  let(:other)    { Proposal.create!(title: 'Another', body: 'Also.', created_by_account_id: account.id) }

  # A pull request as GitHub's REST API lists it, cut down to what is read.
  def pull(number: 7, body: '', state: 'open', merged_at: nil, labels: [], base: 'shadow')
    {
      'number' => number, 'title' => "PR #{number}", 'body' => body, 'state' => state, 'merged_at' => merged_at,
      'labels' => labels.map { |name| { 'name' => name } },
      'user' => { 'id' => 4242, 'login' => 'octokat' },
      'base' => { 'ref' => base }
    }
  end

  describe '.proposal_links' do
    it 'reads a Proposal line, a link anywhere, and Part of proposal as partial' do
      body = <<~BODY
        Proposal: 117292062013500413
        See also https://kronk.info/hub/kommons/p/117292062013500999 for context.
        Part of proposal: https://kronk.info/hub/kommons/p/117292062013500555
      BODY

      expect(described_class.proposal_links(body)).to eq([%w(117292062013500413 117292062013500999), %w(117292062013500555)])
    end

    it 'finds nothing in a body that names no proposal' do
      expect(described_class.proposal_links("Fixes #12\n")).to eq([[], []])
      expect(described_class.proposal_links(nil)).to eq([[], []])
    end
  end

  describe '.record!' do
    it 'marks a pull request shipped, with the release, once a merged release into main lists it' do
      described_class.record!([pull(number: 7, body: "Proposal: #{proposal.id}", state: 'closed', merged_at: '2026-12-01T00:00:00Z')])
      release = pull(number: 9, base: 'main', state: 'closed', merged_at: '2026-12-08T00:00:00Z', body: "notes\n<!-- release-prs: 7,8 -->")
                .merge('title' => '2.1.18')

      described_class.record!([release])

      expect(proposal.pull_requests.sole).to have_attributes(stage: 'shipped', release: '2.1.18', shipped_at: Time.utc(2026, 12, 8))

      # A later read of the PR itself, without the shipped label, doesn't undo it.
      described_class.record!([pull(number: 7, body: "Proposal: #{proposal.id}", state: 'closed', merged_at: '2026-12-01T00:00:00Z')])
      expect(proposal.pull_requests.sole).to have_attributes(stage: 'shipped', release: '2.1.18')
    end

    it 'does not ship anything for a release into main that has not merged' do
      described_class.record!([
                                pull(number: 7, body: "Proposal: #{proposal.id}", state: 'closed', merged_at: '2026-12-01T00:00:00Z'),
                                pull(number: 9, base: 'main', body: '<!-- release-prs: 7 -->'),
                              ])

      expect(proposal.pull_requests.sole).to have_attributes(stage: 'merged', release: nil)
    end

    it 'records an open pull request against the proposal it names, with who opened it' do
      described_class.record!([pull(body: "Proposal: #{proposal.id}")])

      expect(proposal.pull_requests.sole).to have_attributes(number: 7, title: 'PR 7', stage: 'open', partial: false, author_uid: '4242', author_login: 'octokat')
    end

    it 'follows it through merged, ready and shipped' do
      body = "Proposal: #{proposal.id}"

      described_class.record!([pull(body: body, state: 'closed', merged_at: '2026-12-11T00:00:00Z')])
      expect(proposal.pull_requests.sole.stage).to eq('merged')

      described_class.record!([pull(body: body, state: 'closed', merged_at: '2026-12-11T00:00:00Z', labels: ['ready to ship'])])
      expect(proposal.pull_requests.sole.stage).to eq('ready')

      described_class.record!([pull(body: body, state: 'closed', merged_at: '2026-12-11T00:00:00Z', labels: ['shipped'])])
      expect(proposal.pull_requests.sole.stage).to eq('shipped')
    end

    it 'marks a Part of proposal pull request partial' do
      described_class.record!([pull(body: "Part of proposal: #{proposal.id}")])

      expect(proposal.pull_requests.sole.partial).to be(true)
    end

    it 'forgets a pull request closed without merging, or one that no longer names the proposal' do
      described_class.record!([pull(body: "Proposal: #{proposal.id}"), pull(number: 8, body: "Proposal: #{proposal.id}")])

      described_class.record!([pull(body: "Proposal: #{proposal.id}", state: 'closed'), pull(number: 8, body: "Proposal: #{other.id}")])

      expect(proposal.pull_requests).to be_empty
      expect(other.pull_requests.sole.number).to eq(8)
    end

    it 'skips ids that are not proposals here, and pull requests into another branch' do
      described_class.record!([pull(body: 'Proposal: 999999999999'), pull(number: 9, body: "Proposal: #{proposal.id}", base: 'main')])

      expect(ProposalPullRequest.count).to eq(0)
    end
  end

  describe '.fetch' do
    let(:url) { 'https://api.github.com/repos/Kronkverse/kronk/pulls?state=all&sort=updated&direction=desc&per_page=50&page=1' }

    it 'returns the list' do
      stub_request(:get, url).to_return(status: 200, body: [pull].to_json)

      expect(described_class.fetch.first['number']).to eq(7)
    end

    it 'returns nil when GitHub says no' do
      stub_request(:get, url).to_return(status: 403, body: '{"message":"API rate limit exceeded"}')

      expect(described_class.fetch).to be_nil
    end
  end

  describe 'what a proposal says about its build', type: :request do
    let(:token)   { Fabricate(:accessible_access_token, resource_owner_id: Fabricate(:user).id, scopes: 'read') }
    let(:headers) { { 'Authorization' => "Bearer #{token.token}" } }

    it 'is nil with no pull request' do
      get "/api/v1/proposals/#{proposal.id}", headers: headers

      expect(response.parsed_body['build']).to be_nil
    end

    it 'takes its stage from the least advanced pull request that finishes it' do
      described_class.record!(
        [
          pull(number: 7, body: "Proposal: #{proposal.id}", state: 'closed', merged_at: '2026-12-11T00:00:00Z', labels: ['shipped']),
          pull(number: 8, body: "Proposal: #{proposal.id}", state: 'closed', merged_at: '2026-12-11T00:00:00Z'),
          pull(number: 9, body: "Part of proposal: #{proposal.id}"),
        ]
      )

      get "/api/v1/proposals/#{proposal.id}", headers: headers
      expect(response.parsed_body['build']).to include('stage' => 'merged')
      expect(response.parsed_body.dig('build', 'pull_requests').pluck('number', 'stage', 'partial')).to eq([[7, 'shipped', false], [8, 'merged', false], [9, 'open', true]])

      get '/api/v1/proposals', headers: headers
      expect(response.parsed_body.find { |p| p['id'] == proposal.id.to_s }.dig('build', 'stage')).to eq('merged')
    end
  end
end
