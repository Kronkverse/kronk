# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Scheduler::KommonsPullRequestsScheduler do
  let(:proposal) { Proposal.create!(title: 'Add a thing', body: 'It would help.', created_by_account_id: Fabricate(:account).id) }
  let(:url)      { 'https://api.github.com/repos/Kronkverse/kronk/pulls?state=all&sort=updated&direction=desc&per_page=50&page=1' }

  it 'records the pull requests GitHub lists' do
    stub_request(:get, url).to_return(
      status: 200,
      body: [{ number: 7, title: 'Add the thing', body: "Proposal: #{proposal.id}", state: 'open', labels: [], user: { id: 4242, login: 'octokat' }, base: { ref: 'shadow' } }].to_json
    )

    described_class.new.perform

    expect(proposal.pull_requests.sole).to have_attributes(number: 7, stage: 'open', author_uid: '4242')
  end

  it 'does nothing, quietly, when GitHub is rate limiting' do
    stub_request(:get, url).to_return(status: 403, body: '{}')

    expect { described_class.new.perform }.to_not raise_error
  end
end
