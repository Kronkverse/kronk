# frozen_string_literal: true

require 'rails_helper'

# New on the Hub (docs/spaces/hub.md): a korner that goes live is announced
# once, by Kronk's own account, into every member's home feed.
RSpec.describe Kronk::KornerLaunches do
  let!(:member) { Fabricate(:user).account }

  def live!(*slugs)
    allow(described_class).to receive(:live_slugs).and_return(slugs)
  end

  it 'records the korners already live the first time, without posting' do
    live!('karporn', 'kronikles')

    expect(described_class.announce_new!).to eq []
    expect(KornerLaunch.pluck(:korner_slug)).to contain_exactly('karporn', 'kronikles')
    expect(KornerLaunch.where.not(status_id: nil)).to be_empty
  end

  it 'announces a korner that goes live later, once, into every member’s home feed' do
    live!('karporn')
    described_class.announce_new!
    live!('karporn', 'kronikles')

    expect(described_class.announce_new!).to eq ['kronikles']
    launch = KornerLaunch.find_by!(korner_slug: 'kronikles')
    expect(launch.status).to have_attributes(visibility: 'public', source_korner: 'hub')
    expect(launch.status.account).to have_attributes(username: Kronk::NewsAccount.username, actor_type: 'Service')
    expect(FeedInsertWorker.jobs.map { |j| j['args'].first(3) }).to include([launch.status.id, member.id, 'home'])

    expect(described_class.announce_new!).to eq []
  end

  it 'posts nothing when the news name belongs to a member' do
    Fabricate(:account, username: Kronk::NewsAccount.username)
    live!('karporn')
    described_class.announce_new!
    live!('karporn', 'kronikles')

    expect(described_class.announce_new!).to eq []
    expect(KornerLaunch.find_by(korner_slug: 'kronikles')).to be_nil
  end

  it 'reaches a Mates-only feed, and shows as a launch card' do
    live!('karporn')
    described_class.announce_new!
    live!('karporn', 'kronikles')
    described_class.announce_new!
    status = KornerLaunch.find_by!(korner_slug: 'kronikles').status

    expect(Kronk::AudienceScope.filter_statuses(member, [status], 'mates')).to eq [status]

    json = REST::StatusSerializer.new(status, scope: nil, scope_name: :current_user).as_json
    expect(json[:korner_launch]).to include(slug: 'kronikles', name: 'Kronikles', url: '/hub/kronikles')
  end
end
