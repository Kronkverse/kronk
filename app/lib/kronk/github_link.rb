# frozen_string_literal: true

module Kronk
  # Connecting a member's GitHub account (docs/spaces/kommons.md, GitHub), so
  # the pull requests they open can be told apart as theirs. A plain OAuth
  # web flow that asks GitHub for nothing but who they are: no scopes, and
  # the access token is thrown away once it has answered that.
  #
  # Deliberately not a devise/omniauth provider: that would put "sign in with
  # GitHub" on the login page and could create accounts, and Kronk is
  # invite-only. This only ever attaches GitHub to someone already signed in.
  module GithubLink
    module_function

    PROVIDER = 'github'
    Failed = Class.new(StandardError)

    def configured?
      ENV['GITHUB_LINK_CLIENT_ID'].present? && ENV['GITHUB_LINK_CLIENT_SECRET'].present?
    end

    def authorize_url(state:, redirect_uri:)
      "https://github.com/login/oauth/authorize?#{{ client_id: ENV.fetch('GITHUB_LINK_CLIENT_ID'), redirect_uri: redirect_uri, state: state }.to_query}"
    end

    # The GitHub account behind a callback's code: { uid:, login: }.
    def account_for(code:, redirect_uri:)
      token = post_json(
        'https://github.com/login/oauth/access_token',
        client_id: ENV.fetch('GITHUB_LINK_CLIENT_ID'),
        client_secret: ENV.fetch('GITHUB_LINK_CLIENT_SECRET'),
        code: code,
        redirect_uri: redirect_uri
      )['access_token']
      raise Failed, 'no access token' if token.blank?

      user = Request.new(:get, 'https://api.github.com/user')
                    .add_headers('Accept' => 'application/vnd.github+json', 'Authorization' => "Bearer #{token}")
                    .perform { |res| res.code == 200 ? JSON.parse(res.body_with_limit) : {} }
      raise Failed, 'no user' if user['id'].blank?

      { uid: user['id'].to_s, login: user['login'].to_s }
    rescue *Mastodon::HTTP_CONNECTION_ERRORS, Mastodon::Error, JSON::ParserError => e
      raise Failed, e.class.name
    end

    def identity_of(user)
      Identity.find_by(user_id: user.id, provider: PROVIDER)
    end

    def post_json(url, form)
      Request.new(:post, url, form: form).add_headers('Accept' => 'application/json')
             .perform { |res| res.code == 200 ? JSON.parse(res.body_with_limit) : {} }
    end
  end
end
