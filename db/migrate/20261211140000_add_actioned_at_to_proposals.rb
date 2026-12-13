# frozen_string_literal: true

# When a proposal was actioned, so it can close itself fourteen days later
# (docs/spaces/kommons.md, Lifecycle). Everything already actioned gets a
# fresh fourteen days from this deploy rather than closing all at once.
class AddActionedAtToProposals < ActiveRecord::Migration[8.0]
  def up
    add_column :proposals, :actioned_at, :datetime
    safety_assured { execute 'UPDATE proposals SET actioned_at = NOW() WHERE status = 3' }
  end

  def down
    remove_column :proposals, :actioned_at
  end
end
