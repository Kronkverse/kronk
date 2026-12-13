# frozen_string_literal: true

# Library: books people have read, and their reflections on them
# (docs/spaces/library.md). Three tables:
#
#   library_books              — a book: title and author, and a match key
#                                (both lowercased, punctuation and spaces
#                                collapsed) so two people posting the same
#                                book land on one page. Nothing personal.
#   library_reflections        — one person's post about one book, one per
#                                person per book. Its audience is its feed
#                                post's (`status_id`), as an event's is.
#   library_reflection_photos  — that person's photos, ordered.
class CreateLibrary < ActiveRecord::Migration[8.1]
  def change
    create_table :library_books do |t|
      t.string :title, null: false, limit: 240
      t.string :author, null: false, limit: 240
      t.string :match_key, null: false
      t.timestamps
      t.index :match_key, unique: true
    end

    create_table :library_reflections do |t|
      t.references :library_book, null: false, foreign_key: { on_delete: :cascade }
      t.references :account, null: false, foreign_key: { on_delete: :cascade }
      t.text :body
      t.boolean :lendable, null: false, default: false
      t.references :status,
                   null: true,
                   foreign_key: { on_delete: :nullify },
                   index: { unique: true, where: 'status_id IS NOT NULL', name: 'index_library_reflections_on_status_id_unique' }
      t.timestamps
      t.index [:library_book_id, :account_id], unique: true, name: 'index_library_reflections_on_book_and_account'
    end

    create_table :library_reflection_photos do |t|
      t.references :library_reflection, null: false, foreign_key: { on_delete: :cascade }
      t.references :media_attachment, null: true, foreign_key: { on_delete: :nullify }
      t.integer :position, null: false, default: 0
      t.timestamps
      t.index [:library_reflection_id, :position], name: 'index_library_reflection_photos_on_reflection_and_position'
    end
  end
end
