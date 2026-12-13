# frozen_string_literal: true

# A projekt's own schedule (docs/spaces/freethedream.md, Schedule; Tal,
# 2026-12-13: "should be able to create a schedule without needing to
# create/konnect an event first"): lines kept on the projekt itself, with
# no event. Read by whoever can see the projekt, kept by anyone in it
# (`konnectable_by?`, as its Konnect). An event's schedule stays the
# event's (Api::V1::Events::SchedulesController).
#
#   GET    /api/v1/freethedream/projects/:project_id/schedule
#   POST   /api/v1/freethedream/projects/:project_id/schedule/lines      (day, start, end, title, note)
#   PATCH  /api/v1/freethedream/projects/:project_id/schedule/lines/:id
#   DELETE /api/v1/freethedream/projects/:project_id/schedule/lines/:id
class Api::V1::Freethedream::SchedulesController < Api::V1::Freethedream::BaseController
  before_action :set_project
  before_action -> { permit!(editor?) }, except: :show
  before_action :set_line, only: [:update, :destroy]

  def show
    render json: schedule_json
  end

  def create
    line = @project.schedule_lines.new(line_params.merge(created_by_account: current_account))
    return render_invalid(line) unless line.save

    render json: schedule_json
  end

  def update
    return render_invalid(@line) unless @line.update(line_params)

    render json: schedule_json
  end

  def destroy
    @line.destroy!
    render json: schedule_json
  end

  private

  # The projekt's, not a Komponent's: a Komponent's schedules are its events'.
  def set_project
    @project = Freethedream::Project.find(params[:project_id])
    require_visible!(@project)
    raise ActiveRecord::RecordNotFound unless @project.top?
  end

  def editor?
    @project.konnectable_by?(current_account)
  end

  def set_line
    @line = @project.schedule_lines.find(params[:id])
  end

  # `start` and `end` are "HH:MM"; an empty end clears it.
  def line_params
    attrs = params.permit(:day, :title, :note).to_h
    attrs[:start_minute] = EventScheduleLine.minutes(params[:start]) if params.key?(:start)
    attrs[:end_minute] = EventScheduleLine.minutes(params[:end]) if params.key?(:end)
    attrs
  end

  def schedule_json
    { lines: @project.schedule_lines.reload.map(&:as_line_json), can_edit: editor?, projekt: nil }
  end
end
