# frozen_string_literal: true

# A Kronikle's own cover photo (docs/spaces/kronikles.md, The composer),
# shown on its feed card, its directory tile and above it in the reader.
class AddCoverToChronicles < ActiveRecord::Migration[8.0]
  disable_ddl_transaction!

  def change
    add_column :chronicles, :cover_media_attachment_id, :bigint
    add_index :chronicles, :cover_media_attachment_id, algorithm: :concurrently
    safety_assured { add_foreign_key :chronicles, :media_attachments, column: :cover_media_attachment_id, on_delete: :nullify }
  end
end
