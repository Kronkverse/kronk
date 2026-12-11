# frozen_string_literal: true

# Every ten minutes: read the repo's recently updated pull requests and
# record which proposals they build (Kronk::GithubPulls). One page is the
# 50 most recently updated, plenty between runs; pass more pages to catch
# up after a long gap (`Scheduler::KommonsPullRequestsScheduler.new.perform(10)`).
class Scheduler::KommonsPullRequestsScheduler
  include Sidekiq::Worker

  sidekiq_options retry: 0

  def perform(pages = 1)
    (1..pages).each do |page|
      pulls = Kronk::GithubPulls.fetch(page: page)
      break if pulls.blank?

      Kronk::GithubPulls.record!(pulls)
    end

    # Every run, not only when GitHub answered: someone may have connected
    # their GitHub since the last one.
    Kronk::BuilderRewards.pay_owed!
  end
end
