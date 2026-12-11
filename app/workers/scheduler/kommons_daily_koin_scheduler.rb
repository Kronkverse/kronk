# frozen_string_literal: true

# Releases the daily Koin (Kronk::DailyKoin). Runs hourly and does nothing
# once the day has been released, so a missed run is made up the next hour.
class Scheduler::KommonsDailyKoinScheduler
  include Sidekiq::Worker

  sidekiq_options retry: 0

  def perform
    Kronk::DailyKoin.release!
  end
end
