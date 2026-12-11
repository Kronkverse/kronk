# frozen_string_literal: true

# Where a claimed proposal sits on the Plan (docs/spaces/kommons.md, The
# Plan): now, next, later, or ongoing (a Direction). Nil unless claimed.
# Everything claimed today starts in now.
class AddHorizonToProposals < ActiveRecord::Migration[8.0]
  def up
    add_column :proposals, :horizon, :integer
    add_column :proposals, :horizon_note, :string
    safety_assured { execute 'UPDATE proposals SET horizon = 0 WHERE status = 7' }
  end

  def down
    remove_column :proposals, :horizon_note
    remove_column :proposals, :horizon
  end
end
