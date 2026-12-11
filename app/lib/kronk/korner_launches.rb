# frozen_string_literal: true

# New on the Hub (docs/spaces/hub.md): when a korner goes live on the Hub,
# a post from Kronk's own account says so and reaches every member's home
# feed once, whatever their Mates or feed width (Tal, 2026-12-11).
#
# Live means `enforced: true` and not a core space: the Hub's live tiles.
# The first run records every korner already live, without posting, so
# switching this on doesn't announce what everyone already has.
module Kronk
  module KornerLaunches
    module_function

    def live_slugs
      Kronk::KornerRegistry.all.select { |m| m.enforced && !m.core? && m.hub_visible != false }.map(&:slug)
    end

    # Announces any korner that has gone live since the last run. Returns
    # the slugs it announced.
    def announce_new!
      live = live_slugs
      if KornerLaunch.none?
        now = Time.current
        live.each { |slug| KornerLaunch.create!(korner_slug: slug, launched_at: now) }
        return []
      end

      fresh = live - KornerLaunch.pluck(:korner_slug)
      fresh.select { |slug| announce!(slug) }
    end

    # Posts one korner's launch and fans it out to every member. Not inside
    # a transaction: PostStatusService must not run in one.
    def announce!(slug)
      manifest = Kronk::KornerRegistry.find(slug)
      account = Kronk::NewsAccount.find_or_create
      return false if manifest.nil? || account.nil?

      status = PostStatusService.new.call(account, text: text_for(manifest), visibility: 'public')
      status.update_column(:source_korner, 'hub') # feed card discriminator; the Hub can't be tuned out of
      KornerLaunch.create!(korner_slug: slug, status: status, launched_at: Time.current)
      fan_out!(status)
      true
    end

    # Into every active local member's home feed, as a Krew post reaches its
    # Krew (FanOutOnWriteService#deliver_to_krew_members!).
    def fan_out!(status)
      ids = Account.local.without_suspended.where.not(id: status.account_id).joins(:user).merge(User.confirmed.approved).pluck(:id)
      ids.each_slice(1000) do |batch|
        FeedInsertWorker.push_bulk(batch) { |account_id| [status.id, account_id, 'home', { 'update' => false }] }
      end
    end

    # The post's text, for anything that shows it as plain text; the feed
    # shows the card instead.
    def text_for(manifest)
      tagline = manifest.tagline.presence || manifest.purpose
      ["New on the Hub: #{manifest.name}", tagline, "/hub/#{manifest.slug}"].compact_blank.join("\n\n")
    end
  end
end
