# frozen_string_literal: true

# When the release that carried a pull request merged into main. Builder
# rewards are for work that shipped after they were decided, so the date has
# to be kept (docs/spaces/kommons.md, Koin and backing).
class AddShippedAtToProposalPullRequests < ActiveRecord::Migration[8.0]
  def change
    add_column :proposal_pull_requests, :shipped_at, :datetime
  end
end
