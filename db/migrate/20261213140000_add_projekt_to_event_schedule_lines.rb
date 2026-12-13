# frozen_string_literal: true

# A schedule line belongs to an event or, for a projekt with no event to
# hang it on, to the projekt itself (Tal, 2026-12-13: "should be able to
# create a schedule without needing to create/konnect an event first").
# Exactly one of the two.
class AddProjektToEventScheduleLines < ActiveRecord::Migration[8.1]
  def change
    change_column_null :event_schedule_lines, :event_id, true
    # Both tables are small.
    safety_assured do
      add_reference :event_schedule_lines, :freethedream_project, foreign_key: { on_delete: :cascade }, index: { where: 'freethedream_project_id IS NOT NULL' }
      add_check_constraint :event_schedule_lines, 'num_nonnulls(event_id, freethedream_project_id) = 1', name: 'event_schedule_lines_one_owner'
    end
  end
end
