# frozen_string_literal: true

# The GitHub side of the Kommons (docs/spaces/kommons.md, GitHub):
#
# - identities.login: the GitHub login of a linked account, for "Connected as
#   @login". The link itself is the row's provider + uid (GitHub's numeric
#   id, which survives a rename).
# - proposal_pull_requests: the pull requests that name a proposal, read
#   from the public repo, with who opened each and how far it has got.
class CreateProposalPullRequests < ActiveRecord::Migration[8.0]
  def change
    add_column :identities, :login, :string

    create_table :proposal_pull_requests do |t|
      t.references :proposal, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.integer :number, null: false
      t.string :title, null: false, default: ''
      t.string :author_uid
      t.string :author_login
      t.boolean :partial, null: false, default: false
      t.integer :stage, null: false, default: 0
      t.string :release
      t.timestamps
    end

    add_index :proposal_pull_requests, [:proposal_id, :number], unique: true
    add_index :proposal_pull_requests, :number
  end
end
