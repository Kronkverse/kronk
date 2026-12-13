# frozen_string_literal: true

# The account Kronk itself posts as (docs/spaces/hub.md, New on the Hub): a
# local service account, made the first time it is needed, that posts only
# Kronk's own news. Its name and picture aren't shown on those posts; it
# exists so they are ordinary posts people can froth and reply to.
#
# The username is KRONK_NEWS_USERNAME, `kronk` by default. If that name
# already belongs to a member (not a service account), Kronk posts nothing
# rather than speak as them.
module Kronk
  module NewsAccount
    module_function

    def username
      ENV.fetch('KRONK_NEWS_USERNAME', 'kronk')
    end

    # The account, made if missing; nil if the name belongs to a member.
    def find_or_create
      account = Account.find_local(username)
      return account if account&.actor_type == 'Service'
      return nil if account

      create!
    end

    def create!
      account = Account.new(username: username, actor_type: 'Service', discoverable: false, display_name: 'Kronk')
      user = User.new(email: "#{username}@#{Rails.configuration.x.local_domain}", password: SecureRandom.hex(32),
                      agreement: true, bypass_registration_checks: true, account: account)
      user.save!
      user.mark_email_as_confirmed!
      user.approve!
      account
    end
  end
end
