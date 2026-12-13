# frozen_string_literal: true

# An Android app's own file, uploaded to its Kollection page and served by
# its Get the app button (docs/spaces/kollection.md).
class AddApkToKollectionApps < ActiveRecord::Migration[8.1]
  def change
    add_column :kollection_apps, :apk_file_name, :string
    add_column :kollection_apps, :apk_content_type, :string
    add_column :kollection_apps, :apk_file_size, :bigint
    add_column :kollection_apps, :apk_updated_at, :datetime
  end
end
