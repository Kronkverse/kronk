# frozen_string_literal: true

# A comment with replies, deleted by its writer, stays as "This comment has
# been removed" so the replies under it keep their place (Kommons "Edit
# comment", Tal 2026-12-21). Its words go; this marks that it was removed.
class AddCommentRemovedAtToStatuses < ActiveRecord::Migration[8.1]
  def change
    add_column :statuses, :comment_removed_at, :datetime
  end
end
