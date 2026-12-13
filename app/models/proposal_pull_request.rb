# frozen_string_literal: true

# A GitHub pull request that names a proposal, and how far it has got.
# Written only by Kronk::GithubPulls (the ten-minute sync). `partial` is a PR
# that said `Part of proposal:`, one of several, so it doesn't finish the
# proposal on its own. author_uid is GitHub's numeric id for whoever opened
# it: the builder, matched to a member through Identity (provider 'github').
class ProposalPullRequest < ApplicationRecord
  belongs_to :proposal

  # In the order the work moves: open on GitHub, merged (so on shadow),
  # marked ready to ship, shipped. Shipped means it reached main: a merged
  # release PR lists it, and `release` is that release's version.
  enum :stage, { open: 0, merged: 1, ready: 2, shipped: 3 }, prefix: :stage

  def url
    "https://github.com/#{Kronk::GithubPulls.repo}/pull/#{number}"
  end

  # What a proposal says about its build: every PR, and the stage of the
  # least advanced one that finishes it (nil when none does yet).
  def self.build_for(pull_requests)
    return nil if pull_requests.empty?

    finishing = pull_requests.reject(&:partial)
    {
      stage: finishing.min_by { |pr| stages[pr.stage] }&.stage,
      pull_requests: pull_requests.sort_by(&:number).map do |pr|
        { number: pr.number, title: pr.title, url: pr.url, stage: pr.stage, partial: pr.partial, release: pr.release }
      end,
    }
  end
end
