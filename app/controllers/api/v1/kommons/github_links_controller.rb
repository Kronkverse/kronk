# frozen_string_literal: true

# Whether the signed-in member has connected GitHub, for Kommons settings,
# and disconnecting it. Connecting is a browser flow: Auth::GithubLinksController.
class Api::V1::Kommons::GithubLinksController < Api::BaseController
  before_action :require_user!

  def show
    render json: link_json
  end

  def destroy
    Kronk::GithubLink.identity_of(current_user)&.destroy!
    render json: link_json
  end

  private

  def link_json
    identity = Kronk::GithubLink.identity_of(current_user)
    { configured: Kronk::GithubLink.configured?, linked: identity.present?, login: identity&.login }
  end
end
