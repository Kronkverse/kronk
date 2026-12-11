# frozen_string_literal: true

# Connecting GitHub to the signed-in member (Kronk::GithubLink). Two
# redirects: out to GitHub, and back with a code. Lands on Kommons settings
# either way, with `github=` saying how it went.
class Auth::GithubLinksController < ApplicationController
  before_action :authenticate_user!
  before_action :require_configured!

  SETTINGS = '/hub/kommons/settings'

  def new
    session[:github_link_state] = SecureRandom.hex(16)
    redirect_to Kronk::GithubLink.authorize_url(state: session[:github_link_state], redirect_uri: auth_github_link_callback_url), allow_other_host: true
  end

  def callback
    state = session.delete(:github_link_state)
    return finish('failed') if state.blank? || params[:code].blank? || !ActiveSupport::SecurityUtils.secure_compare(state, params[:state].to_s)

    github = Kronk::GithubLink.account_for(code: params[:code], redirect_uri: auth_github_link_callback_url)
    return finish('taken') if Identity.where(provider: Kronk::GithubLink::PROVIDER, uid: github[:uid]).where.not(user_id: current_user.id).exists?

    identity = Kronk::GithubLink.identity_of(current_user) || Identity.new(user: current_user, provider: Kronk::GithubLink::PROVIDER)
    identity.update!(uid: github[:uid], login: github[:login])
    finish('connected')
  rescue Kronk::GithubLink::Failed, ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique
    finish('failed')
  end

  private

  def finish(result)
    redirect_to "#{SETTINGS}?github=#{result}"
  end

  def require_configured!
    head 404 unless Kronk::GithubLink.configured?
  end
end
