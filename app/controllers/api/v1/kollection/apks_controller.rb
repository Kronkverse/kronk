# frozen_string_literal: true

# An Android app's own file on its Kollection page (docs/spaces/kollection.md).
# Its keeper or an admin, like editing the app.
#
#   PUT    /api/v1/kollection/apps/:app_id/apk   upload (multipart `file`),
#                                                replacing any before it
#   DELETE /api/v1/kollection/apps/:app_id/apk   take it off
class Api::V1::Kollection::ApksController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write, :'write:accounts' }
  before_action :require_user!
  before_action :set_app

  def update
    @app.apk = params.require(:file)
    @app.save!
    render_app
  end

  def destroy
    @app.apk = nil
    @app.save!
    render_app
  end

  private

  def set_app
    @app = KollectionApp.by_link!(params[:app_id])
    authorize @app, :manage?
  end

  def render_app
    render json: @app.reload, serializer: REST::KollectionAppSerializer, detail: true,
           viewer: current_account, connected_ids: KollectionApp.connected_application_ids(current_user, [@app])
  end
end
