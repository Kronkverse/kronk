# frozen_string_literal: true

# Announces korners that have gone live on the Hub since the last run
# (Kronk::KornerLaunches; docs/spaces/hub.md, New on the Hub). A korner goes
# live with a deploy, so a run every ten minutes posts within ten minutes of
# it, with nothing added to the deploy scripts.
class Scheduler::KornerLaunchScheduler
  include Sidekiq::Worker

  sidekiq_options retry: 0, lock: :until_executed

  def perform
    Kronk::KornerLaunches.announce_new!
  end
end
