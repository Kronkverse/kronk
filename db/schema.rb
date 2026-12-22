# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_22_120000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "account_aliases", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "acct", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "uri", default: "", null: false
    t.index ["account_id", "uri"], name: "index_account_aliases_on_account_id_and_uri", unique: true
  end

  create_table "account_conversations", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "conversation_id", null: false
    t.bigint "last_status_id"
    t.integer "lock_version", default: 0, null: false
    t.bigint "participant_account_ids", default: [], null: false, array: true
    t.bigint "status_ids", default: [], null: false, array: true
    t.boolean "unread", default: false, null: false
    t.index ["account_id", "conversation_id", "participant_account_ids"], name: "index_unique_conversations", unique: true
    t.index ["conversation_id"], name: "index_account_conversations_on_conversation_id"
  end

  create_table "account_deletion_requests", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id"], name: "index_account_deletion_requests_on_account_id"
  end

  create_table "account_domain_blocks", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.string "domain", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id", "domain"], name: "index_account_domain_blocks_on_account_id_and_domain", unique: true
  end

  create_table "account_migrations", force: :cascade do |t|
    t.bigint "account_id"
    t.string "acct", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.bigint "followers_count", default: 0, null: false
    t.bigint "target_account_id"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id"], name: "index_account_migrations_on_account_id"
    t.index ["target_account_id"], name: "index_account_migrations_on_target_account_id", where: "(target_account_id IS NOT NULL)"
  end

  create_table "account_moderation_notes", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.text "content", null: false
    t.datetime "created_at", precision: nil, null: false
    t.bigint "target_account_id", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id"], name: "index_account_moderation_notes_on_account_id"
    t.index ["target_account_id"], name: "index_account_moderation_notes_on_target_account_id"
  end

  create_table "account_notes", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.text "comment", null: false
    t.datetime "created_at", precision: nil, null: false
    t.bigint "target_account_id", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id", "target_account_id"], name: "index_account_notes_on_account_id_and_target_account_id", unique: true
    t.index ["target_account_id"], name: "index_account_notes_on_target_account_id"
  end

  create_table "account_pins", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.bigint "target_account_id", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id", "target_account_id"], name: "index_account_pins_on_account_id_and_target_account_id", unique: true
    t.index ["target_account_id"], name: "index_account_pins_on_target_account_id"
  end

  create_table "account_relationship_severance_events", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.integer "followers_count", default: 0, null: false
    t.integer "following_count", default: 0, null: false
    t.bigint "relationship_severance_event_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "relationship_severance_event_id"], name: "idx_on_account_id_relationship_severance_event_id_7bd82bf20e", unique: true
    t.index ["relationship_severance_event_id"], name: "idx_on_relationship_severance_event_id_403f53e707"
  end

  create_table "account_stats", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.bigint "followers_count", default: 0, null: false
    t.bigint "following_count", default: 0, null: false
    t.datetime "last_status_at", precision: nil
    t.bigint "mates_count", default: 0, null: false
    t.bigint "statuses_count", default: 0, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id"], name: "index_account_stats_on_account_id", unique: true
    t.index ["last_status_at", "account_id"], name: "index_account_stats_on_last_status_at_and_account_id", order: { last_status_at: "DESC NULLS LAST" }
  end

  create_table "account_statuses_cleanup_policies", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.boolean "enabled", default: true, null: false
    t.boolean "keep_direct", default: true, null: false
    t.boolean "keep_media", default: false, null: false
    t.boolean "keep_pinned", default: true, null: false
    t.boolean "keep_polls", default: false, null: false
    t.boolean "keep_self_bookmark", default: true, null: false
    t.boolean "keep_self_fav", default: true, null: false
    t.integer "min_favs"
    t.integer "min_reblogs"
    t.integer "min_status_age", default: 1209600, null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_account_statuses_cleanup_policies_on_account_id"
  end

  create_table "account_verifications", force: :cascade do |t|
    t.bigint "verifier_account_id", null: false
    t.bigint "verified_account_id", null: false
    t.string "layer", null: false
    t.bigint "in_person_bump_id"
    t.datetime "verified_at", null: false
    t.datetime "withdrawn_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["in_person_bump_id"], name: "index_account_verifications_on_in_person_bump_id"
    t.index ["verified_account_id"], name: "index_account_verifications_on_verified_account_id"
    t.index ["verifier_account_id", "verified_account_id", "layer"], name: "index_account_verifications_on_pair_and_layer", unique: true
    t.index ["verifier_account_id"], name: "index_account_verifications_on_verifier_account_id"
  end

  create_table "account_warning_presets", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.text "text", default: "", null: false
    t.string "title", default: "", null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "account_warnings", force: :cascade do |t|
    t.bigint "account_id"
    t.integer "action", default: 0, null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "overruled_at", precision: nil
    t.bigint "report_id"
    t.string "status_ids", array: true
    t.bigint "target_account_id"
    t.text "text", default: "", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id"], name: "index_account_warnings_on_account_id"
    t.index ["target_account_id"], name: "index_account_warnings_on_target_account_id"
  end

  create_table "accounts", id: :bigint, default: -> { "timestamp_id('accounts'::text)" }, force: :cascade do |t|
    t.string "actor_type"
    t.string "also_known_as", array: true
    t.string "attribution_domains", default: [], array: true
    t.string "avatar_content_type"
    t.string "avatar_file_name"
    t.integer "avatar_file_size"
    t.string "avatar_remote_url"
    t.integer "avatar_storage_schema_version"
    t.datetime "avatar_updated_at", precision: nil
    t.datetime "created_at", precision: nil, null: false
    t.boolean "discoverable"
    t.string "display_name", default: "", null: false
    t.string "domain"
    t.string "featured_collection_url"
    t.jsonb "fields"
    t.string "first_nations_country"
    t.string "first_nations_country_born"
    t.string "followers_url", default: "", null: false
    t.string "following_url", default: "", null: false
    t.string "header_content_type"
    t.string "header_file_name"
    t.integer "header_file_size"
    t.string "header_remote_url", default: "", null: false
    t.integer "header_storage_schema_version"
    t.datetime "header_updated_at", precision: nil
    t.boolean "hide_collections"
    t.integer "id_scheme", default: 1
    t.string "inbox_url", default: "", null: false
    t.boolean "indexable", default: false, null: false
    t.integer "kommunity_discoverability", default: 0, null: false
    t.datetime "last_webfingered_at", precision: nil
    t.boolean "locked", default: true, null: false
    t.boolean "memorial", default: false, null: false
    t.bigint "moved_to_account_id"
    t.text "note", default: "", null: false
    t.string "outbox_url", default: "", null: false
    t.text "private_key"
    t.integer "profile_visibility", default: 0, null: false
    t.integer "protocol", default: 0, null: false
    t.text "public_key", default: "", null: false
    t.datetime "requested_review_at", precision: nil
    t.datetime "reviewed_at", precision: nil
    t.datetime "sensitized_at", precision: nil
    t.string "shared_inbox_url", default: "", null: false
    t.datetime "silenced_at", precision: nil
    t.datetime "suspended_at", precision: nil
    t.integer "suspension_origin"
    t.boolean "trendable"
    t.datetime "updated_at", precision: nil, null: false
    t.string "uri", default: "", null: false
    t.string "url"
    t.string "username", default: "", null: false
    t.index "(((setweight(to_tsvector('simple'::regconfig, (display_name)::text), 'A'::\"char\") || setweight(to_tsvector('simple'::regconfig, (username)::text), 'B'::\"char\")) || setweight(to_tsvector('simple'::regconfig, (COALESCE(domain, ''::character varying))::text), 'C'::\"char\")))", name: "search_index", using: :gin
    t.index "lower((username)::text), COALESCE(lower((domain)::text), ''::text)", name: "index_accounts_on_username_and_domain_lower", unique: true
    t.index ["domain", "id"], name: "index_accounts_on_domain_and_id"
    t.index ["kommunity_discoverability"], name: "index_accounts_on_kommunity_discoverability"
    t.index ["moved_to_account_id"], name: "index_accounts_on_moved_to_account_id", where: "(moved_to_account_id IS NOT NULL)"
    t.index ["uri"], name: "index_accounts_on_uri"
    t.index ["url"], name: "index_accounts_on_url", opclass: :text_pattern_ops, where: "(url IS NOT NULL)"
  end

  create_table "accounts_tags", primary_key: ["tag_id", "account_id"], force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "tag_id", null: false
    t.index ["account_id", "tag_id"], name: "index_accounts_tags_on_account_id_and_tag_id"
  end

  create_table "admin_action_logs", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "action", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.string "human_identifier"
    t.string "permalink"
    t.string "route_param"
    t.bigint "target_id"
    t.string "target_type"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id"], name: "index_admin_action_logs_on_account_id"
    t.index ["target_type", "target_id"], name: "index_admin_action_logs_on_target_type_and_target_id"
  end

  create_table "album_contribution_requests", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "album_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_album_contribution_requests_on_account_id"
    t.index ["album_id", "account_id"], name: "index_album_contribution_requests_on_album_id_and_account_id", unique: true
  end

  create_table "album_contributors", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "album_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_album_contributors_on_account_id"
    t.index ["album_id", "account_id"], name: "index_album_contributors_on_album_and_account", unique: true
    t.index ["album_id"], name: "index_album_contributors_on_album_id"
  end

  create_table "album_drafts", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "media_attachment_ids", default: [], null: false, array: true
    t.jsonb "params", default: {}, null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_album_drafts_on_account_id"
    t.index ["media_attachment_ids"], name: "index_album_drafts_on_media_attachment_ids", using: :gin
  end

  create_table "album_krews", force: :cascade do |t|
    t.bigint "album_id", null: false
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.boolean "for_contribution", default: false, null: false
    t.bigint "krew_id", null: false
    t.index ["album_id", "krew_id"], name: "index_album_krews_on_album_and_krew", unique: true
    t.index ["album_id"], name: "index_album_krews_on_album_id"
    t.index ["krew_id"], name: "index_album_krews_on_krew_id"
  end

  create_table "album_photo_batches", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "album_id", null: false
    t.datetime "created_at", null: false
    t.bigint "status_id"
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_album_photo_batches_on_account_id"
    t.index ["album_id"], name: "index_album_photo_batches_on_album_id"
    t.index ["status_id"], name: "index_album_photo_batches_on_status_id", unique: true
  end

  create_table "album_photos", force: :cascade do |t|
    t.bigint "album_id", null: false
    t.bigint "batch_id"
    t.text "caption"
    t.bigint "contributor_id", null: false
    t.datetime "created_at", null: false
    t.text "external_url"
    t.bigint "media_attachment_id"
    t.bigint "status_id"
    t.datetime "updated_at", null: false
    t.index ["album_id", "created_at"], name: "index_album_photos_on_album_and_created_at"
    t.index ["album_id"], name: "index_album_photos_on_album_id"
    t.index ["batch_id"], name: "index_album_photos_on_batch_id"
    t.index ["contributor_id"], name: "index_album_photos_on_contributor_id"
    t.index ["media_attachment_id"], name: "index_album_photos_on_media_attachment_id"
    t.index ["status_id"], name: "index_album_photos_on_status_id", where: "(status_id IS NOT NULL)"
  end

  create_table "album_viewers", force: :cascade do |t|
    t.bigint "album_id", null: false
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_album_viewers_on_account_id"
    t.index ["album_id", "account_id"], name: "index_album_viewers_on_album_id_and_account_id", unique: true
  end

  create_table "albums", force: :cascade do |t|
    t.integer "contribution", default: 0, null: false
    t.bigint "cover_media_attachment_id"
    t.datetime "created_at", null: false
    t.text "description"
    t.bigint "krew_id"
    t.bigint "owner_id", null: false
    t.string "slug", null: false
    t.bigint "status_id"
    t.string "title", limit: 240, null: false
    t.datetime "updated_at", null: false
    t.integer "visibility", default: 0, null: false
    t.boolean "quiet", default: false, null: false
    t.index ["contribution"], name: "index_albums_on_contribution"
    t.index ["cover_media_attachment_id"], name: "index_albums_on_cover_media_attachment_id"
    t.index ["krew_id"], name: "index_albums_on_krew_id"
    t.index ["owner_id"], name: "index_albums_on_owner_id"
    t.index ["slug"], name: "index_albums_on_slug", unique: true
    t.index ["status_id"], name: "index_albums_on_status_id_unique", unique: true, where: "(status_id IS NOT NULL)"
    t.index ["visibility"], name: "index_albums_on_visibility"
  end

  create_table "announcement_mutes", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "announcement_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id", "announcement_id"], name: "index_announcement_mutes_on_account_id_and_announcement_id", unique: true
    t.index ["announcement_id"], name: "index_announcement_mutes_on_announcement_id"
  end

  create_table "announcement_reactions", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "announcement_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.bigint "custom_emoji_id"
    t.string "name", default: "", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id", "announcement_id", "name"], name: "index_announcement_reactions_on_account_id_and_announcement_id", unique: true
    t.index ["announcement_id"], name: "index_announcement_reactions_on_announcement_id"
    t.index ["custom_emoji_id"], name: "index_announcement_reactions_on_custom_emoji_id", where: "(custom_emoji_id IS NOT NULL)"
  end

  create_table "announcements", force: :cascade do |t|
    t.boolean "all_day", default: false, null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "ends_at", precision: nil
    t.datetime "notification_sent_at"
    t.boolean "published", default: false, null: false
    t.datetime "published_at", precision: nil
    t.datetime "scheduled_at", precision: nil
    t.datetime "starts_at", precision: nil
    t.bigint "status_ids", array: true
    t.text "text", default: "", null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "annual_report_statuses_per_account_counts", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "statuses_count", null: false
    t.integer "year", null: false
    t.index ["year", "account_id"], name: "idx_on_year_account_id_ff3e167cef", unique: true
  end

  create_table "answers", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.text "body", null: false
    t.integer "choice_index"
    t.datetime "created_at", null: false
    t.jsonb "edit_history", default: [], null: false
    t.integer "pin_position"
    t.datetime "pinned_at"
    t.bigint "question_id", null: false
    t.jsonb "settings", default: {}, null: false
    t.bigint "status_id"
    t.datetime "updated_at", null: false
    t.string "visibility_scope", default: "mates", null: false
    t.index ["account_id", "pin_position"], name: "index_answers_on_account_id_and_pin_position", where: "(pinned_at IS NOT NULL)"
    t.index ["account_id"], name: "index_answers_on_account_id"
    t.index ["question_id", "account_id"], name: "index_answers_on_question_id_and_account_id", unique: true
    t.index ["question_id"], name: "index_answers_on_question_id"
    t.index ["status_id"], name: "index_answers_on_status_id", unique: true, where: "(status_id IS NOT NULL)"
  end

  create_table "anthemos_asks", force: :cascade do |t|
    t.string "token", null: false
    t.bigint "account_id", null: false
    t.bigint "anthemos_link_id"
    t.string "kind", null: false
    t.jsonb "payload", default: {}, null: false
    t.string "status", default: "waiting", null: false
    t.string "result"
    t.datetime "expires_at", null: false
    t.datetime "answered_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_anthemos_asks_on_account_id"
    t.index ["anthemos_link_id"], name: "index_anthemos_asks_on_anthemos_link_id"
    t.index ["token"], name: "index_anthemos_asks_on_token", unique: true
  end

  create_table "anthemos_links", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.string "device_name", null: false
    t.datetime "last_used_at"
    t.text "public_key", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_anthemos_links_on_account_id"
  end

  create_table "appeals", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "account_warning_id", null: false
    t.datetime "approved_at", precision: nil
    t.bigint "approved_by_account_id"
    t.datetime "created_at", null: false
    t.datetime "rejected_at", precision: nil
    t.bigint "rejected_by_account_id"
    t.text "text", default: "", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_appeals_on_account_id"
    t.index ["account_warning_id"], name: "index_appeals_on_account_warning_id", unique: true
    t.index ["approved_by_account_id"], name: "index_appeals_on_approved_by_account_id", where: "(approved_by_account_id IS NOT NULL)"
    t.index ["rejected_by_account_id"], name: "index_appeals_on_rejected_by_account_id", where: "(rejected_by_account_id IS NOT NULL)"
  end

  create_table "art_piece_photos", force: :cascade do |t|
    t.bigint "art_piece_id", null: false
    t.text "caption"
    t.datetime "created_at", null: false
    t.bigint "media_attachment_id"
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["art_piece_id", "position"], name: "index_art_piece_photos_on_piece_and_position"
    t.index ["art_piece_id"], name: "index_art_piece_photos_on_art_piece_id"
    t.index ["media_attachment_id"], name: "index_art_piece_photos_on_media_attachment_id"
  end

  create_table "art_pieces", force: :cascade do |t|
    t.integer "availability", default: 0, null: false
    t.bigint "cover_media_attachment_id"
    t.datetime "created_at", null: false
    t.decimal "depth", precision: 8, scale: 2
    t.text "description"
    t.string "edition", limit: 80
    t.integer "featured_position"
    t.decimal "height", precision: 8, scale: 2
    t.integer "kind", default: 0, null: false
    t.string "medium", limit: 160
    t.string "mediums", default: [], null: false, array: true
    t.bigint "owner_id", null: false
    t.bigint "price_cents"
    t.string "price_currency", default: "AUD", null: false
    t.string "size_unit", limit: 2, default: "cm", null: false
    t.bigint "status_id"
    t.string "title", limit: 240, null: false
    t.datetime "updated_at", null: false
    t.integer "visibility", default: 0, null: false
    t.decimal "width", precision: 8, scale: 2
    t.integer "year_made"
    t.string "slug", null: false
    t.boolean "quiet", default: false, null: false
    t.index ["cover_media_attachment_id"], name: "index_art_pieces_on_cover_media_attachment_id"
    t.index ["kind"], name: "index_art_pieces_on_kind"
    t.index ["owner_id"], name: "index_art_pieces_on_owner_id"
    t.index ["slug"], name: "index_art_pieces_on_slug", unique: true
    t.index ["status_id"], name: "index_art_pieces_on_status_id_unique", unique: true, where: "(status_id IS NOT NULL)"
    t.index ["visibility"], name: "index_art_pieces_on_visibility"
  end

  create_table "art_portfolios", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "commission_currency", default: "AUD", null: false
    t.string "commission_note"
    t.bigint "commission_price_cents"
    t.datetime "created_at", null: false
    t.string "mediums", default: [], null: false, array: true
    t.boolean "open_for_commissions", default: false, null: false
    t.text "statement"
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_art_portfolios_on_account_id", unique: true
  end

  create_table "backups", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.string "dump_content_type"
    t.string "dump_file_name"
    t.bigint "dump_file_size"
    t.datetime "dump_updated_at", precision: nil
    t.boolean "processed", default: false, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "user_id"
    t.index ["user_id"], name: "index_backups_on_user_id"
  end

  create_table "blocks", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.bigint "target_account_id", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "uri"
    t.index ["account_id", "target_account_id"], name: "index_blocks_on_account_id_and_target_account_id", unique: true
    t.index ["target_account_id"], name: "index_blocks_on_target_account_id"
  end

  create_table "bookmarks", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.bigint "status_id", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id", "status_id"], name: "index_bookmarks_on_account_id_and_status_id", unique: true
    t.index ["status_id"], name: "index_bookmarks_on_status_id"
  end

  create_table "booth_live_moments", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "artist"
    t.integer "at_seconds", default: 0, null: false
    t.text "body", default: "", null: false
    t.bigint "booth_live_id", null: false
    t.datetime "created_at", null: false
    t.string "kind", null: false
    t.string "title"
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_booth_live_moments_on_account_id"
    t.index ["booth_live_id", "id"], name: "index_booth_live_moments_on_booth_live_id_and_id"
  end

  create_table "booth_live_reminders", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "booth_live_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "booth_live_id"], name: "index_booth_live_reminders_on_account_id_and_booth_live_id", unique: true
    t.index ["account_id"], name: "index_booth_live_reminders_on_account_id"
    t.index ["booth_live_id"], name: "index_booth_live_reminders_on_booth_live_id"
  end

  create_table "booth_lives", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "booth_set_id"
    t.datetime "created_at", null: false
    t.text "description", default: "", null: false
    t.datetime "ended_at"
    t.string "genres", default: [], null: false, array: true
    t.string "room_key", null: false
    t.datetime "started_at"
    t.datetime "starts_at", null: false
    t.bigint "status_id"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.integer "visibility", default: 0, null: false
    t.boolean "quiet", default: false, null: false
    t.index ["account_id"], name: "index_booth_lives_on_account_id"
    t.index ["booth_set_id"], name: "index_booth_lives_on_booth_set_id"
    t.index ["room_key"], name: "index_booth_lives_on_room_key", unique: true
    t.index ["starts_at"], name: "index_booth_lives_on_starts_at"
  end

  create_table "booth_sample_packs", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "cover_attachment_id"
    t.datetime "created_at", null: false
    t.text "description", default: "", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_booth_sample_packs_on_account_id"
    t.index ["cover_attachment_id"], name: "index_booth_sample_packs_on_cover_attachment_id"
  end

  create_table "booth_sample_requests", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "booth_sample_id", null: false
    t.datetime "created_at", null: false
    t.string "state", default: "pending", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_booth_sample_requests_on_account_id"
    t.index ["booth_sample_id", "account_id"], name: "index_booth_sample_requests_on_booth_sample_id_and_account_id", unique: true
  end

  create_table "booth_samples", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "audio_attachment_id", null: false
    t.bigint "booth_sample_pack_id"
    t.integer "bpm"
    t.datetime "created_at", null: false
    t.integer "duration_seconds", null: false
    t.string "genre"
    t.string "musical_key"
    t.integer "position", default: 0, null: false
    t.string "sample_type", null: false
    t.string "terms", default: "free", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.string "vibes", default: [], null: false, array: true
    t.index ["account_id"], name: "index_booth_samples_on_account_id"
    t.index ["audio_attachment_id"], name: "index_booth_samples_on_audio_attachment_id"
    t.index ["booth_sample_pack_id"], name: "index_booth_samples_on_booth_sample_pack_id"
  end

  create_table "booth_set_artists", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "booth_set_id", null: false
    t.datetime "created_at", null: false
    t.string "name"
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
    t.boolean "verified", default: false, null: false
    t.index ["account_id"], name: "index_booth_set_artists_on_account_id"
    t.index ["booth_set_id", "account_id"], name: "index_booth_set_artists_on_booth_set_id_and_account_id", unique: true, where: "(account_id IS NOT NULL)"
    t.index ["booth_set_id"], name: "index_booth_set_artists_on_booth_set_id"
  end

  create_table "booth_set_samples", force: :cascade do |t|
    t.bigint "booth_sample_id", null: false
    t.bigint "booth_set_id", null: false
    t.datetime "created_at", null: false
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["booth_sample_id"], name: "index_booth_set_samples_on_booth_sample_id"
    t.index ["booth_set_id", "booth_sample_id"], name: "index_booth_set_samples_on_booth_set_id_and_booth_sample_id", unique: true
  end

  create_table "booth_set_saves", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "booth_set_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "booth_set_id"], name: "index_booth_set_saves_on_account_id_and_booth_set_id", unique: true
    t.index ["account_id"], name: "index_booth_set_saves_on_account_id"
    t.index ["booth_set_id"], name: "index_booth_set_saves_on_booth_set_id"
  end

  create_table "booth_set_tracks", force: :cascade do |t|
    t.bigint "audio_attachment_id", null: false
    t.bigint "booth_set_id", null: false
    t.datetime "created_at", null: false
    t.integer "duration_seconds"
    t.integer "position", default: 0, null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["audio_attachment_id"], name: "index_booth_set_tracks_on_audio_attachment_id"
    t.index ["booth_set_id", "position"], name: "index_booth_set_tracks_on_booth_set_id_and_position"
  end

  create_table "booth_sets", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "artist_name", null: false
    t.bigint "audio_attachment_id"
    t.bigint "cover_attachment_id"
    t.integer "cover_offset_y", default: 50, null: false
    t.datetime "created_at", null: false
    t.text "description", default: "", null: false
    t.integer "duration_seconds"
    t.datetime "event_date"
    t.string "event_name"
    t.string "genres", default: [], null: false, array: true
    t.string "kind", default: "mix", null: false
    t.integer "play_count", default: 0, null: false
    t.boolean "published", default: true, null: false
    t.bigint "shared_status_id"
    t.bigint "status_id"
    t.string "title", null: false
    t.jsonb "tracklist", default: [], null: false
    t.datetime "updated_at", null: false
    t.string "vibes", default: [], null: false, array: true
    t.index ["account_id"], name: "index_booth_sets_on_account_id"
    t.index ["audio_attachment_id"], name: "index_booth_sets_on_audio_attachment_id"
    t.index ["cover_attachment_id"], name: "index_booth_sets_on_cover_attachment_id"
    t.index ["shared_status_id"], name: "index_booth_sets_on_shared_status_id", unique: true
    t.index ["status_id"], name: "index_booth_sets_on_status_id", unique: true, where: "(status_id IS NOT NULL)"
  end

  create_table "booth_shoutouts", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.integer "at_seconds"
    t.text "body", null: false
    t.bigint "booth_set_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "booth_set_track_id"
    t.index ["account_id"], name: "index_booth_shoutouts_on_account_id"
    t.index ["booth_set_id", "created_at"], name: "index_booth_shoutouts_on_booth_set_id_and_created_at"
    t.index ["booth_set_id"], name: "index_booth_shoutouts_on_booth_set_id"
    t.index ["booth_set_track_id"], name: "index_booth_shoutouts_on_booth_set_track_id"
  end

  create_table "budget_items", force: :cascade do |t|
    t.decimal "cost_estimate", precision: 10, scale: 2
    t.datetime "created_at", null: false
    t.string "currency", default: "NZD"
    t.string "description", null: false
    t.bigint "proposal_id", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["proposal_id"], name: "index_budget_items_on_proposal_id"
  end

  create_table "bulk_import_rows", force: :cascade do |t|
    t.bigint "bulk_import_id", null: false
    t.datetime "created_at", null: false
    t.jsonb "data"
    t.datetime "updated_at", null: false
    t.index ["bulk_import_id"], name: "index_bulk_import_rows_on_bulk_import_id"
  end

  create_table "bulk_imports", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "finished_at", precision: nil
    t.integer "imported_items", default: 0, null: false
    t.boolean "likely_mismatched", default: false, null: false
    t.string "original_filename", default: "", null: false
    t.boolean "overwrite", default: false, null: false
    t.integer "processed_items", default: 0, null: false
    t.integer "state", null: false
    t.integer "total_items", default: 0, null: false
    t.integer "type", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_bulk_imports_on_account_id"
    t.index ["id"], name: "index_bulk_imports_unconfirmed", where: "(state = 0)"
  end

  create_table "call_recordings", force: :cascade do |t|
    t.bigint "booth_live_id"
    t.datetime "completed_at"
    t.string "content_type", null: false
    t.datetime "created_at", null: false
    t.integer "duration"
    t.string "filename", null: false
    t.bigint "huddle_session_id"
    t.string "kind", null: false
    t.string "media", default: "video", null: false
    t.bigint "pair_id"
    t.bigint "size", null: false
    t.bigint "started_by_account_id"
    t.string "status", default: "pending", null: false
    t.string "storage_key", null: false
    t.datetime "updated_at", null: false
    t.index ["booth_live_id"], name: "index_call_recordings_on_booth_live_id"
    t.index ["huddle_session_id"], name: "index_call_recordings_on_huddle_session_id"
    t.index ["kind", "status", "created_at"], name: "index_call_recordings_on_kind_and_status_and_created_at"
    t.index ["pair_id"], name: "index_call_recordings_on_pair_id"
    t.index ["started_by_account_id"], name: "index_call_recordings_on_started_by_account_id"
    t.index ["storage_key"], name: "index_call_recordings_on_storage_key", unique: true
  end

  create_table "canonical_email_blocks", force: :cascade do |t|
    t.string "canonical_email_hash", default: "", null: false
    t.datetime "created_at", null: false
    t.bigint "reference_account_id"
    t.datetime "updated_at", null: false
    t.index ["canonical_email_hash"], name: "index_canonical_email_blocks_on_canonical_email_hash", unique: true
    t.index ["reference_account_id"], name: "index_canonical_email_blocks_on_reference_account_id"
  end

  create_table "challenge_conditions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "met_at"
    t.bigint "proposal_vote_id", null: false
    t.text "text", null: false
    t.datetime "updated_at", null: false
    t.index ["proposal_vote_id"], name: "index_challenge_conditions_on_proposal_vote_id"
  end

  create_table "challenge_responses", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.text "body", null: false
    t.bigint "challenge_condition_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_challenge_responses_on_account_id"
    t.index ["challenge_condition_id"], name: "index_challenge_responses_on_challenge_condition_id"
  end

  create_table "chronicle_pictures", force: :cascade do |t|
    t.bigint "chronicle_id", null: false
    t.datetime "created_at", null: false
    t.bigint "media_attachment_id", null: false
    t.datetime "updated_at", null: false
    t.index ["chronicle_id", "media_attachment_id"], name: "idx_on_chronicle_id_media_attachment_id_b1e54c119c", unique: true
    t.index ["media_attachment_id"], name: "index_chronicle_pictures_on_media_attachment_id"
  end

  create_table "chronicle_series", force: :cascade do |t|
    t.bigint "cover_media_attachment_id"
    t.datetime "created_at", null: false
    t.text "description", default: "", null: false
    t.bigint "owner_id", null: false
    t.string "title", limit: 240, null: false
    t.datetime "updated_at", null: false
    t.index ["cover_media_attachment_id"], name: "index_chronicle_series_on_cover_media_attachment_id"
    t.index ["owner_id"], name: "index_chronicle_series_on_owner_id"
  end

  create_table "chronicles", force: :cascade do |t|
    t.text "body", default: "", null: false
    t.datetime "created_at", null: false
    t.integer "kind", default: 0, null: false
    t.bigint "owner_id", null: false
    t.bigint "series_id"
    t.integer "series_position"
    t.bigint "status_id"
    t.string "title", limit: 240, null: false
    t.datetime "updated_at", null: false
    t.integer "visibility", default: 0, null: false
    t.bigint "cover_media_attachment_id"
    t.string "slug", null: false
    t.boolean "quiet", default: false, null: false
    t.index ["cover_media_attachment_id"], name: "index_chronicles_on_cover_media_attachment_id"
    t.index ["kind"], name: "index_chronicles_on_kind"
    t.index ["owner_id"], name: "index_chronicles_on_owner_id"
    t.index ["series_id", "series_position"], name: "index_chronicles_on_series_id_and_series_position"
    t.index ["slug"], name: "index_chronicles_on_slug", unique: true
    t.index ["status_id"], name: "index_chronicles_on_status_id_unique", unique: true, where: "(status_id IS NOT NULL)"
    t.index ["visibility"], name: "index_chronicles_on_visibility"
  end

  create_table "conversation_mutes", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "conversation_id", null: false
    t.index ["account_id", "conversation_id"], name: "index_conversation_mutes_on_account_id_and_conversation_id", unique: true
  end

  create_table "conversations", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.bigint "parent_account_id"
    t.bigint "parent_status_id"
    t.datetime "updated_at", precision: nil, null: false
    t.string "uri"
    t.index ["parent_status_id"], name: "index_conversations_on_parent_status_id", unique: true, where: "(parent_status_id IS NOT NULL)"
    t.index ["uri"], name: "index_conversations_on_uri", unique: true, opclass: :text_pattern_ops, where: "(uri IS NOT NULL)"
  end

  create_table "custom_emoji_categories", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.string "name"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["name"], name: "index_custom_emoji_categories_on_name", unique: true
  end

  create_table "custom_emojis", force: :cascade do |t|
    t.bigint "category_id"
    t.datetime "created_at", precision: nil, null: false
    t.boolean "disabled", default: false, null: false
    t.string "domain"
    t.string "image_content_type"
    t.string "image_file_name"
    t.integer "image_file_size"
    t.string "image_remote_url"
    t.integer "image_storage_schema_version"
    t.datetime "image_updated_at", precision: nil
    t.string "shortcode", default: "", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "uri"
    t.boolean "visible_in_picker", default: true, null: false
    t.index ["shortcode", "domain"], name: "index_custom_emojis_on_shortcode_and_domain", unique: true
  end

  create_table "custom_filter_keywords", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "custom_filter_id", null: false
    t.text "keyword", default: "", null: false
    t.datetime "updated_at", null: false
    t.boolean "whole_word", default: true, null: false
    t.index ["custom_filter_id"], name: "index_custom_filter_keywords_on_custom_filter_id"
  end

  create_table "custom_filter_statuses", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "custom_filter_id", null: false
    t.bigint "status_id", null: false
    t.datetime "updated_at", null: false
    t.index ["custom_filter_id"], name: "index_custom_filter_statuses_on_custom_filter_id"
    t.index ["status_id", "custom_filter_id"], name: "index_custom_filter_statuses_on_status_id_and_custom_filter_id", unique: true
  end

  create_table "custom_filters", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.integer "action", default: 0, null: false
    t.string "context", default: [], null: false, array: true
    t.datetime "created_at", precision: nil, null: false
    t.datetime "expires_at", precision: nil
    t.text "phrase", default: "", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id"], name: "index_custom_filters_on_account_id"
  end

  create_table "cycle_days", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.date "day", null: false
    t.string "flow"
    t.text "note", default: "", null: false
    t.string "symptoms", default: [], null: false, array: true
    t.datetime "updated_at", null: false
    t.index ["account_id", "day"], name: "index_cycle_days_on_account_id_and_day", unique: true
  end

  create_table "cycle_logs", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.date "ended_on"
    t.date "started_on", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "started_on"], name: "index_cycle_logs_on_account_and_started_on_desc", order: { started_on: :desc }
    t.index ["account_id"], name: "index_cycle_logs_on_account_id"
  end

  create_table "cycle_profiles", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.integer "cycle_length", default: 28, null: false
    t.integer "period_length", default: 5, null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_cycle_profiles_on_account_id", unique: true
  end

  create_table "domain_allows", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.string "domain", default: "", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["domain"], name: "index_domain_allows_on_domain", unique: true
  end

  create_table "domain_blocks", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.string "domain", default: "", null: false
    t.boolean "obfuscate", default: false, null: false
    t.text "private_comment"
    t.text "public_comment"
    t.boolean "reject_media", default: false, null: false
    t.boolean "reject_reports", default: false, null: false
    t.integer "severity", default: 0
    t.datetime "updated_at", precision: nil, null: false
    t.index ["domain"], name: "index_domain_blocks_on_domain", unique: true
  end

  create_table "drafts", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "context"
    t.datetime "created_at", null: false
    t.string "kind", default: "post", null: false
    t.string "korner", default: "feed", null: false
    t.bigint "media_attachment_ids", default: [], null: false, array: true
    t.jsonb "params", default: {}, null: false
    t.datetime "updated_at", null: false
    t.integer "version", default: 1, null: false
    t.index ["account_id", "korner", "kind", "updated_at"], name: "index_drafts_on_composer"
  end

  create_table "email_domain_blocks", force: :cascade do |t|
    t.boolean "allow_with_approval", default: false, null: false
    t.datetime "created_at", precision: nil, null: false
    t.string "domain", default: "", null: false
    t.bigint "parent_id"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["domain"], name: "index_email_domain_blocks_on_domain", unique: true
  end

  create_table "event_invitations", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "event_id", null: false
    t.bigint "invited_by_id", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_event_invitations_on_account_id"
    t.index ["event_id", "account_id"], name: "index_event_invitations_on_event_id_and_account_id", unique: true
    t.index ["event_id"], name: "index_event_invitations_on_event_id"
    t.index ["invited_by_id"], name: "index_event_invitations_on_invited_by_id"
  end

  create_table "event_rsvps", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "event_id", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_event_rsvps_on_account_id"
    t.index ["event_id", "account_id"], name: "index_event_rsvps_on_event_id_and_account_id", unique: true
    t.index ["event_id"], name: "index_event_rsvps_on_event_id"
  end

  create_table "event_schedule_lines", force: :cascade do |t|
    t.bigint "event_id"
    t.date "day", null: false
    t.integer "start_minute", null: false
    t.integer "end_minute"
    t.string "title", default: "", null: false
    t.string "note", default: "", null: false
    t.bigint "created_by_account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "freethedream_project_id"
    t.index ["event_id"], name: "index_event_schedule_lines_on_event_id"
    t.index ["freethedream_project_id"], name: "index_event_schedule_lines_on_freethedream_project_id", where: "(freethedream_project_id IS NOT NULL)"
    t.check_constraint "num_nonnulls(event_id, freethedream_project_id) = 1", name: "event_schedule_lines_one_owner"
  end

  create_table "events", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.boolean "cancelled", default: false, null: false
    t.datetime "created_at", null: false
    t.text "description", default: "", null: false
    t.datetime "end_time"
    t.integer "event_type", default: 0, null: false
    t.integer "going_count", default: 0, null: false
    t.string "huddle_url"
    t.bigint "image_id"
    t.integer "interested_count", default: 0, null: false
    t.boolean "invite_only", default: false, null: false
    t.string "location_name"
    t.string "location_url"
    t.integer "max_attendees"
    t.date "occurrence_date"
    t.bigint "parent_event_id"
    t.string "recurrence_rule"
    t.boolean "rsvp_enabled", default: true, null: false
    t.string "slug", null: false
    t.boolean "spawn_album", default: false, null: false
    t.datetime "start_time", null: false
    t.bigint "status_id"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_events_on_account_id"
    t.index ["image_id"], name: "index_events_on_image_id"
    t.index ["parent_event_id"], name: "index_events_on_parent_event_id"
    t.index ["slug"], name: "index_events_on_slug", unique: true
    t.index ["status_id"], name: "index_events_on_status_id"
  end

  create_table "fasp_backfill_requests", force: :cascade do |t|
    t.string "category", null: false
    t.datetime "created_at", null: false
    t.string "cursor"
    t.bigint "fasp_provider_id", null: false
    t.boolean "fulfilled", default: false, null: false
    t.integer "max_count", default: 100, null: false
    t.datetime "updated_at", null: false
    t.index ["fasp_provider_id"], name: "index_fasp_backfill_requests_on_fasp_provider_id"
  end

  create_table "fasp_debug_callbacks", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "fasp_provider_id", null: false
    t.string "ip", null: false
    t.text "request_body", null: false
    t.datetime "updated_at", null: false
    t.index ["fasp_provider_id"], name: "index_fasp_debug_callbacks_on_fasp_provider_id"
  end

  create_table "fasp_follow_recommendations", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "recommended_account_id", null: false
    t.bigint "requesting_account_id", null: false
    t.datetime "updated_at", null: false
    t.index ["recommended_account_id"], name: "index_fasp_follow_recommendations_on_recommended_account_id"
    t.index ["requesting_account_id"], name: "index_fasp_follow_recommendations_on_requesting_account_id"
  end

  create_table "fasp_providers", force: :cascade do |t|
    t.string "base_url", null: false
    t.jsonb "capabilities", default: [], null: false
    t.boolean "confirmed", default: false, null: false
    t.string "contact_email"
    t.datetime "created_at", null: false
    t.datetime "delivery_last_failed_at"
    t.string "fediverse_account"
    t.string "name", null: false
    t.jsonb "privacy_policy"
    t.string "provider_public_key_pem", null: false
    t.string "remote_identifier", null: false
    t.string "server_private_key_pem", null: false
    t.string "sign_in_url"
    t.datetime "updated_at", null: false
    t.index ["base_url"], name: "index_fasp_providers_on_base_url", unique: true
  end

  create_table "fasp_subscriptions", force: :cascade do |t|
    t.string "category", null: false
    t.datetime "created_at", null: false
    t.bigint "fasp_provider_id", null: false
    t.integer "max_batch_size", null: false
    t.string "subscription_type", null: false
    t.integer "threshold_likes"
    t.integer "threshold_replies"
    t.integer "threshold_shares"
    t.integer "threshold_timeframe"
    t.datetime "updated_at", null: false
    t.index ["fasp_provider_id"], name: "index_fasp_subscriptions_on_fasp_provider_id"
  end

  create_table "favourites", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.bigint "status_id", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id", "id"], name: "index_favourites_on_account_id_and_id"
    t.index ["account_id", "status_id"], name: "index_favourites_on_account_id_and_status_id", unique: true
    t.index ["status_id"], name: "index_favourites_on_status_id"
  end

  create_table "featured_tags", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "last_status_at", precision: nil
    t.string "name"
    t.bigint "statuses_count", default: 0, null: false
    t.bigint "tag_id", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id", "tag_id"], name: "index_featured_tags_on_account_id_and_tag_id", unique: true
    t.index ["tag_id"], name: "index_featured_tags_on_tag_id"
  end

  create_table "films", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.bigint "owner_id", null: false
    t.bigint "status_id"
    t.string "title", limit: 240, null: false
    t.datetime "updated_at", null: false
    t.bigint "video_media_attachment_id"
    t.integer "visibility", default: 0, null: false
    t.string "slug", null: false
    t.boolean "quiet", default: false, null: false
    t.index ["owner_id"], name: "index_films_on_owner_id"
    t.index ["slug"], name: "index_films_on_slug", unique: true
    t.index ["status_id"], name: "index_films_on_status_id_unique", unique: true, where: "(status_id IS NOT NULL)"
    t.index ["video_media_attachment_id"], name: "index_films_on_video_media_attachment_id"
    t.index ["visibility"], name: "index_films_on_visibility"
  end

  create_table "follow_recommendation_mutes", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "target_account_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "target_account_id"], name: "idx_on_account_id_target_account_id_a8c8ddf44e", unique: true
    t.index ["target_account_id"], name: "index_follow_recommendation_mutes_on_target_account_id"
  end

  create_table "follow_recommendation_suppressions", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_follow_recommendation_suppressions_on_account_id", unique: true
  end

  create_table "follow_requests", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.string "languages", array: true
    t.boolean "notify", default: false, null: false
    t.boolean "show_reblogs", default: true, null: false
    t.bigint "target_account_id", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "uri"
    t.index ["account_id", "target_account_id"], name: "index_follow_requests_on_account_id_and_target_account_id", unique: true
  end

  create_table "follows", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.string "languages", array: true
    t.boolean "notify", default: false, null: false
    t.boolean "show_reblogs", default: true, null: false
    t.bigint "target_account_id", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "uri"
    t.index ["account_id", "target_account_id"], name: "index_follows_on_account_id_and_target_account_id", unique: true
    t.index ["target_account_id", "account_id"], name: "index_follows_on_target_account_id_and_account_id"
  end

  create_table "freethedream_activities", force: :cascade do |t|
    t.bigint "account_id"
    t.datetime "created_at", null: false
    t.jsonb "data", default: {}, null: false
    t.bigint "item_id"
    t.bigint "project_id", null: false
    t.bigint "root_id", null: false
    t.datetime "updated_at", null: false
    t.string "verb", null: false
    t.index ["account_id"], name: "index_freethedream_activities_on_account_id"
    t.index ["project_id"], name: "index_freethedream_activities_on_project_id"
    t.index ["root_id"], name: "index_freethedream_activities_on_root_id"
  end

  create_table "freethedream_assignments", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "project_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_freethedream_assignments_on_account_id"
    t.index ["project_id", "account_id"], name: "index_freethedream_assignments_on_project_id_and_account_id", unique: true
  end

  create_table "freethedream_claims", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "item_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_freethedream_claims_on_account_id"
    t.index ["item_id"], name: "index_freethedream_claims_on_item_id"
    t.index ["item_id", "account_id"], name: "index_freethedream_claims_on_item_id_and_account_id", unique: true
  end

  create_table "freethedream_comments", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.bigint "parent_id"
    t.bigint "quoted_item_id"
    t.datetime "resolved_at"
    t.bigint "resolved_by_id"
    t.bigint "subject_id", null: false
    t.string "subject_type", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_freethedream_comments_on_account_id"
    t.index ["parent_id"], name: "index_freethedream_comments_on_parent_id"
    t.index ["quoted_item_id"], name: "index_freethedream_comments_on_quoted_item_id"
    t.index ["subject_type", "subject_id"], name: "index_freethedream_comments_on_subject_type_and_subject_id"
  end

  create_table "freethedream_dependencies", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "depends_on_id", null: false
    t.bigint "project_id", null: false
    t.datetime "updated_at", null: false
    t.index ["depends_on_id"], name: "index_freethedream_dependencies_on_depends_on_id"
    t.index ["project_id"], name: "index_freethedream_dependencies_on_project_id"
    t.index ["project_id", "depends_on_id"], name: "index_freethedream_dependencies_pair", unique: true
  end

  create_table "freethedream_documents", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.jsonb "data", default: {}, null: false
    t.string "key", null: false
    t.string "kind", null: false
    t.datetime "updated_at", null: false
    t.bigint "updated_by_account_id"
    t.index ["kind", "key"], name: "index_freethedream_documents_on_kind_and_key", unique: true
  end

  create_table "freethedream_gang_members", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "project_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_freethedream_gang_members_on_account_id"
    t.index ["project_id", "account_id"], name: "index_freethedream_gang_members_on_project_id_and_account_id", unique: true
  end

  create_table "freethedream_items", force: :cascade do |t|
    t.text "body", default: "", null: false
    t.integer "category"
    t.datetime "created_at", null: false
    t.datetime "done_at"
    t.integer "kind", null: false
    t.boolean "more_welcome", default: false, null: false
    t.bigint "mycelium_item_id"
    t.bigint "need_id"
    t.bigint "owner_id"
    t.integer "quantity", default: 1, null: false
    t.bigint "question_id"
    t.bigint "root_id", null: false
    t.string "slug", null: false
    t.bigint "source_idea_id"
    t.integer "task", default: 0, null: false
    t.string "title", null: false
    t.string "unit", default: "", null: false
    t.datetime "updated_at", null: false
    t.index ["mycelium_item_id"], name: "index_freethedream_items_on_mycelium_item_id"
    t.index ["need_id"], name: "index_freethedream_items_on_need_id"
    t.index ["owner_id"], name: "index_freethedream_items_on_owner_id"
    t.index ["question_id"], name: "index_freethedream_items_on_question_id", where: "(question_id IS NOT NULL)"
    t.index ["root_id"], name: "index_freethedream_items_on_root_id"
    t.index ["slug"], name: "index_freethedream_items_on_slug", unique: true
    t.index ["source_idea_id"], name: "index_freethedream_items_on_source_idea_id"
  end

  create_table "freethedream_memberships", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "project_id", null: false
    t.integer "state", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_freethedream_memberships_on_account_id"
    t.index ["project_id"], name: "index_freethedream_memberships_on_project_id"
    t.index ["project_id", "account_id"], name: "index_freethedream_memberships_on_project_id_and_account_id", unique: true
  end

  create_table "freethedream_mycelium_items", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.integer "category", null: false
    t.datetime "created_at", null: false
    t.text "note", default: "", null: false
    t.integer "quantity", default: 1, null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_freethedream_mycelium_items_on_account_id"
  end

  create_table "freethedream_placements", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "item_id", null: false
    t.bigint "project_id", null: false
    t.datetime "updated_at", null: false
    t.index ["item_id"], name: "index_freethedream_placements_on_item_id"
    t.index ["item_id", "project_id"], name: "index_freethedream_placements_on_item_id_and_project_id", unique: true
    t.index ["project_id"], name: "index_freethedream_placements_on_project_id"
  end

  create_table "freethedream_projects", force: :cascade do |t|
    t.datetime "begun_at"
    t.bigint "cover_media_attachment_id"
    t.datetime "created_at", null: false
    t.text "description", default: "", null: false
    t.datetime "done_at"
    t.date "ends_on"
    t.integer "joining", default: 0, null: false
    t.integer "kind"
    t.bigint "krew_id"
    t.string "location", default: "", null: false
    t.bigint "owner_id"
    t.bigint "parent_id"
    t.bigint "root_id"
    t.string "section_order", default: [], null: false, array: true
    t.string "slug", null: false
    t.bigint "source_idea_id"
    t.string "spaces", default: [], null: false, array: true
    t.date "starts_on"
    t.integer "threshold_people"
    t.integer "threshold_things"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["cover_media_attachment_id"], name: "index_freethedream_projects_on_cover_media_attachment_id"
    t.index ["krew_id"], name: "index_freethedream_projects_on_krew_id"
    t.index ["owner_id"], name: "index_freethedream_projects_on_owner_id"
    t.index ["parent_id"], name: "index_freethedream_projects_on_parent_id"
    t.index ["root_id"], name: "index_freethedream_projects_on_root_id"
    t.index ["slug"], name: "index_freethedream_projects_on_slug", unique: true
    t.index ["source_idea_id"], name: "index_freethedream_projects_on_source_idea_id"
  end

  create_table "freethedream_reads", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "project_id", null: false
    t.datetime "seen_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "project_id"], name: "index_freethedream_reads_on_account_id_and_project_id", unique: true
    t.index ["project_id"], name: "index_freethedream_reads_on_project_id"
  end

  create_table "freethedream_suggestions", force: :cascade do |t|
    t.bigint "item_id", null: false
    t.bigint "account_id", null: false
    t.bigint "suggested_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_freethedream_suggestions_on_account_id"
    t.index ["item_id", "account_id"], name: "index_freethedream_suggestions_on_item_id_and_account_id", unique: true
  end

  create_table "generated_annual_reports", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.jsonb "data", null: false
    t.integer "schema_version", null: false
    t.datetime "updated_at", null: false
    t.datetime "viewed_at"
    t.integer "year", null: false
    t.index ["account_id", "year"], name: "index_generated_annual_reports_on_account_id_and_year", unique: true
  end

  create_table "huddle_follows", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.boolean "following", default: true, null: false
    t.bigint "huddle_session_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "huddle_session_id"], name: "index_huddle_follows_on_account_id_and_huddle_session_id", unique: true
    t.index ["huddle_session_id"], name: "index_huddle_follows_on_huddle_session_id"
  end

  create_table "huddle_participants", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "huddle_session_id", null: false
    t.datetime "joined_at", null: false
    t.datetime "left_at"
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_huddle_participants_on_account_id"
    t.index ["huddle_session_id", "account_id", "joined_at"], name: "index_huddle_participants_lookup"
    t.index ["huddle_session_id"], name: "index_huddle_participants_on_huddle_session_id"
  end

  create_table "huddle_sessions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.datetime "ended_at"
    t.bigint "freethedream_project_id"
    t.bigint "host_account_id"
    t.string "icon", limit: 32
    t.bigint "krew_id"
    t.datetime "last_active_at"
    t.datetime "retired_at"
    t.datetime "scheduled_end"
    t.datetime "scheduled_start"
    t.string "scope", default: "room", null: false
    t.string "session_url", limit: 400, null: false
    t.string "state", default: "draft", null: false
    t.bigint "status_id"
    t.string "title", limit: 200, null: false
    t.datetime "updated_at", null: false
    t.index ["freethedream_project_id"], name: "index_huddle_sessions_on_freethedream_project_id", unique: true, where: "(freethedream_project_id IS NOT NULL)"
    t.index ["host_account_id"], name: "index_huddle_sessions_on_host_account_id"
    t.index ["krew_id"], name: "index_huddle_sessions_on_krew_id", unique: true, where: "(krew_id IS NOT NULL)"
    t.index ["scheduled_start"], name: "index_huddle_sessions_on_scheduled_start", where: "(scheduled_start IS NOT NULL)"
    t.index ["scope", "last_active_at"], name: "index_huddle_sessions_live_rooms", where: "(retired_at IS NULL)"
    t.index ["state"], name: "index_huddle_sessions_on_state"
    t.index ["status_id"], name: "index_huddle_sessions_on_status_id", unique: true, where: "(status_id IS NOT NULL)"
  end

  create_table "identities", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.string "login"
    t.string "provider", default: "", null: false
    t.string "uid", default: "", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "user_id"
    t.index ["uid", "provider"], name: "index_identities_on_uid_and_provider", unique: true
    t.index ["user_id"], name: "index_identities_on_user_id"
  end

  create_table "in_person_bumps", force: :cascade do |t|
    t.bigint "reader_account_id", null: false
    t.bigint "card_account_id", null: false
    t.string "nonce", null: false
    t.datetime "bumped_at", null: false
    t.text "reader_public_key", null: false
    t.text "card_public_key", null: false
    t.text "reader_signature", null: false
    t.text "card_signature", null: false
    t.datetime "created_at", null: false
    t.index ["card_account_id"], name: "index_in_person_bumps_on_card_account_id"
    t.index ["nonce"], name: "index_in_person_bumps_on_nonce", unique: true
    t.index ["reader_account_id"], name: "index_in_person_bumps_on_reader_account_id"
  end

  create_table "instance_moderation_notes", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.text "content"
    t.datetime "created_at", null: false
    t.string "domain", null: false
    t.datetime "updated_at", null: false
    t.index ["domain"], name: "index_instance_moderation_notes_on_domain"
  end

  create_table "invites", force: :cascade do |t|
    t.boolean "autofollow", default: false, null: false
    t.string "code", default: "", null: false
    t.text "comment"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "expires_at", precision: nil
    t.integer "max_uses"
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "user_id", null: false
    t.integer "uses", default: 0, null: false
    t.index ["code"], name: "index_invites_on_code", unique: true
    t.index ["user_id"], name: "index_invites_on_user_id"
  end

  create_table "ip_blocks", force: :cascade do |t|
    t.text "comment", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "expires_at", precision: nil
    t.inet "ip", default: "0.0.0.0", null: false
    t.integer "severity", default: 0, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["ip"], name: "index_ip_blocks_on_ip", unique: true
  end

  create_table "kar_photos", force: :cascade do |t|
    t.text "caption"
    t.datetime "created_at", null: false
    t.bigint "kar_id", null: false
    t.bigint "media_attachment_id"
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["kar_id", "position"], name: "index_kar_photos_on_kar_and_position"
    t.index ["kar_id"], name: "index_kar_photos_on_kar_id"
    t.index ["media_attachment_id"], name: "index_kar_photos_on_media_attachment_id"
  end

  create_table "kars", force: :cascade do |t|
    t.bigint "cover_media_attachment_id"
    t.datetime "created_at", null: false
    t.text "description"
    t.string "location_label", limit: 240
    t.decimal "location_lat", precision: 9, scale: 6
    t.decimal "location_lng", precision: 9, scale: 6
    t.string "make", limit: 120, null: false
    t.string "model", limit: 120, null: false
    t.bigint "owner_id", null: false
    t.bigint "status_id"
    t.string "title", limit: 240, null: false
    t.datetime "updated_at", null: false
    t.integer "visibility", default: 0, null: false
    t.integer "year", null: false
    t.string "slug", null: false
    t.boolean "quiet", default: false, null: false
    t.index ["cover_media_attachment_id"], name: "index_kars_on_cover_media_attachment_id"
    t.index ["make", "model"], name: "index_kars_on_make_and_model"
    t.index ["owner_id"], name: "index_kars_on_owner_id"
    t.index ["slug"], name: "index_kars_on_slug", unique: true
    t.index ["status_id"], name: "index_kars_on_status_id_unique", unique: true, where: "(status_id IS NOT NULL)"
    t.index ["visibility"], name: "index_kars_on_visibility"
  end

  create_table "kollection_app_screenshots", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "kollection_app_id", null: false
    t.bigint "media_attachment_id", null: false
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["kollection_app_id", "position"], name: "idx_on_kollection_app_id_position_77590e854a"
    t.index ["media_attachment_id"], name: "index_kollection_app_screenshots_on_media_attachment_id", unique: true
  end

  create_table "kollection_apps", force: :cascade do |t|
    t.string "apk_content_type"
    t.string "apk_file_name"
    t.bigint "apk_file_size"
    t.datetime "apk_updated_at"
    t.string "category"
    t.bigint "cover_media_attachment_id"
    t.datetime "created_at", null: false
    t.text "description", default: "", null: false
    t.string "download_url"
    t.bigint "icon_media_attachment_id"
    t.bigint "keeper_id"
    t.string "made_by", default: "", null: false
    t.string "name", null: false
    t.bigint "oauth_application_id"
    t.string "platforms", default: [], null: false, array: true
    t.datetime "pulled_at"
    t.string "slug", null: false
    t.integer "status", default: 0, null: false
    t.string "tagline", default: "", null: false
    t.datetime "updated_at", null: false
    t.string "website"
    t.index ["keeper_id"], name: "index_kollection_apps_on_keeper_id"
    t.index ["oauth_application_id"], name: "index_kollection_apps_on_oauth_application_id", unique: true
    t.index ["slug"], name: "index_kollection_apps_on_slug", unique: true
  end

  create_table "korner_attachments", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "created_by_account_id", null: false
    t.string "kind", null: false
    t.jsonb "metadata"
    t.bigint "source_id", null: false
    t.string "source_slug", null: false
    t.bigint "target_id", null: false
    t.string "target_slug", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_account_id"], name: "index_korner_attachments_on_created_by_account_id"
    t.index ["source_slug", "source_id", "target_slug", "target_id", "kind"], name: "index_korner_attachments_on_endpoints_and_kind", unique: true
    t.index ["source_slug", "source_id"], name: "index_korner_attachments_on_source"
    t.index ["target_slug", "target_id"], name: "index_korner_attachments_on_target"
  end

  create_table "korner_content_views", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "content_id", null: false
    t.datetime "created_at", null: false
    t.string "korner_slug", null: false
    t.index ["account_id", "korner_slug", "content_id"], name: "index_korner_content_views_uniqueness", unique: true
    t.index ["account_id", "korner_slug"], name: "index_korner_content_views_on_account_id_and_korner_slug"
    t.index ["account_id"], name: "index_korner_content_views_on_account_id"
  end

  create_table "korner_launches", force: :cascade do |t|
    t.string "korner_slug", null: false
    t.bigint "status_id"
    t.datetime "launched_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["korner_slug"], name: "index_korner_launches_on_korner_slug", unique: true
    t.index ["status_id"], name: "index_korner_launches_on_status_id", unique: true, where: "(status_id IS NOT NULL)"
  end

  create_table "korner_seen_markers", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "baseline_id", default: 0, null: false
    t.datetime "created_at", null: false
    t.string "korner_slug", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "korner_slug"], name: "index_korner_seen_markers_on_account_id_and_korner_slug", unique: true
    t.index ["account_id"], name: "index_korner_seen_markers_on_account_id"
  end

  create_table "korner_tune_outs", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.string "korner_slug", null: false
    t.datetime "tuned_out_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "korner_slug"], name: "index_korner_tune_outs_on_account_id_and_korner_slug", unique: true
    t.index ["account_id"], name: "index_korner_tune_outs_on_account_id"
    t.index ["korner_slug"], name: "index_korner_tune_outs_on_korner_slug"
  end

  create_table "kosmic_updates", force: :cascade do |t|
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.date "on_date", null: false
    t.datetime "published_at"
    t.jsonb "seasonal_context", default: {}, null: false
    t.bigint "status_id"
    t.datetime "updated_at", null: false
    t.index ["on_date"], name: "index_kosmic_updates_on_on_date", unique: true
    t.index ["published_at"], name: "index_kosmic_updates_on_published_at", where: "(published_at IS NOT NULL)"
    t.index ["status_id"], name: "index_kosmic_updates_on_status_id", unique: true, where: "(status_id IS NOT NULL)"
  end

  create_table "krew_join_requests", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "krew_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_krew_join_requests_on_account_id"
    t.index ["krew_id", "account_id"], name: "index_krew_join_requests_on_krew_id_and_account_id", unique: true
    t.index ["krew_id"], name: "index_krew_join_requests_on_krew_id"
  end

  create_table "krew_korners", force: :cascade do |t|
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.string "korner", null: false
    t.bigint "krew_id", null: false
    t.index ["krew_id", "korner"], name: "index_krew_korners_on_krew_id_and_korner", unique: true
    t.index ["krew_id"], name: "index_krew_korners_on_krew_id"
  end

  create_table "krew_memberships", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "joined_at", null: false
    t.bigint "krew_id", null: false
    t.string "role", default: "member", null: false
    t.bigint "rsvp_event_id"
    t.string "source", default: "direct", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_krew_memberships_on_account_id"
    t.index ["krew_id", "account_id"], name: "index_krew_memberships_on_krew_id_and_account_id", unique: true
    t.index ["krew_id", "role"], name: "index_krew_memberships_on_krew_id_and_role"
    t.index ["krew_id"], name: "index_krew_memberships_on_krew_id"
    t.index ["rsvp_event_id"], name: "index_krew_memberships_on_rsvp_event_id"
    t.index ["source"], name: "index_krew_memberships_on_source"
  end

  create_table "krew_requirements", force: :cascade do |t|
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.bigint "event_id"
    t.string "kind", null: false
    t.bigint "krew_id", null: false
    t.string "region"
    t.jsonb "vouch_params"
    t.index ["event_id"], name: "index_krew_requirements_on_event_id"
    t.index ["kind"], name: "index_krew_requirements_on_kind"
    t.index ["krew_id"], name: "index_krew_requirements_on_krew_id"
  end

  create_table "krews", force: :cascade do |t|
    t.string "access", default: "open", null: false
    t.datetime "archived_at"
    t.datetime "created_at", null: false
    t.text "description"
    t.boolean "discoverable", default: false, null: false
    t.string "governance_framework", default: "peer_support", null: false
    t.integer "governance_threshold"
    t.string "image_content_type"
    t.string "image_file_name"
    t.integer "image_file_size"
    t.datetime "image_updated_at"
    t.string "invite_token"
    t.datetime "last_activity_at"
    t.integer "member_count", default: 0, null: false
    t.string "name", null: false
    t.string "section_order", default: [], null: false, array: true
    t.bigint "seeded_by_account_id"
    t.string "slug", null: false
    t.datetime "updated_at", null: false
    t.index ["access"], name: "index_krews_on_access"
    t.index ["archived_at"], name: "index_krews_on_archived_at", where: "(archived_at IS NOT NULL)"
    t.index ["discoverable"], name: "index_krews_on_discoverable", where: "(discoverable = true)"
    t.index ["invite_token"], name: "index_krews_on_invite_token", unique: true, where: "(invite_token IS NOT NULL)"
    t.index ["last_activity_at"], name: "index_krews_on_last_activity_at", order: :desc
    t.index ["seeded_by_account_id"], name: "index_krews_on_seeded_by_account_id"
    t.index ["slug"], name: "index_krews_on_slug", unique: true
  end

  create_table "library_books", force: :cascade do |t|
    t.string "title", limit: 240, null: false
    t.string "author", limit: 240, null: false
    t.string "match_key", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "slug", null: false
    t.index ["match_key"], name: "index_library_books_on_match_key", unique: true
    t.index ["slug"], name: "index_library_books_on_slug", unique: true
  end

  create_table "library_reflection_photos", force: :cascade do |t|
    t.bigint "library_reflection_id", null: false
    t.bigint "media_attachment_id"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["library_reflection_id", "position"], name: "index_library_reflection_photos_on_reflection_and_position"
    t.index ["library_reflection_id"], name: "index_library_reflection_photos_on_library_reflection_id"
    t.index ["media_attachment_id"], name: "index_library_reflection_photos_on_media_attachment_id"
  end

  create_table "library_reflections", force: :cascade do |t|
    t.bigint "library_book_id", null: false
    t.bigint "account_id", null: false
    t.text "body"
    t.boolean "lendable", default: false, null: false
    t.bigint "status_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_library_reflections_on_account_id"
    t.index ["library_book_id", "account_id"], name: "index_library_reflections_on_book_and_account", unique: true
    t.index ["library_book_id"], name: "index_library_reflections_on_library_book_id"
    t.index ["status_id"], name: "index_library_reflections_on_status_id_unique", unique: true, where: "(status_id IS NOT NULL)"
  end

  create_table "link_redirects", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.string "slug", null: false
    t.datetime "updated_at", null: false
    t.index ["record_type", "record_id"], name: "index_link_redirects_on_record_type_and_record_id"
    t.index ["record_type", "slug"], name: "index_link_redirects_on_record_type_and_slug", unique: true
  end

  create_table "list_accounts", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "follow_id"
    t.bigint "follow_request_id"
    t.bigint "list_id", null: false
    t.index ["account_id", "list_id"], name: "index_list_accounts_on_account_id_and_list_id", unique: true
    t.index ["follow_id"], name: "index_list_accounts_on_follow_id", where: "(follow_id IS NOT NULL)"
    t.index ["follow_request_id"], name: "index_list_accounts_on_follow_request_id", where: "(follow_request_id IS NOT NULL)"
    t.index ["list_id", "account_id"], name: "index_list_accounts_on_list_id_and_account_id"
  end

  create_table "listing_offers", force: :cascade do |t|
    t.integer "amount_cents"
    t.datetime "cancelled_at"
    t.bigint "cancelled_by_id"
    t.jsonb "choices", default: {}, null: false
    t.datetime "created_at", null: false
    t.text "details"
    t.datetime "ends_at"
    t.bigint "listing_id", null: false
    t.text "message"
    t.bigint "offerer_id", null: false
    t.string "price_currency", limit: 3
    t.integer "quantity", default: 1, null: false
    t.datetime "responded_at"
    t.jsonb "route", default: {}, null: false
    t.datetime "starts_at"
    t.string "state", default: "pending", null: false
    t.bigint "ticket_date_id"
    t.integer "total_cents"
    t.datetime "updated_at", null: false
    t.datetime "delivered_at"
    t.datetime "completed_at"
    t.index ["listing_id", "offerer_id"], name: "index_listing_offers_on_listing_id_and_offerer_id"
    t.index ["listing_id", "starts_at"], name: "index_listing_offers_on_listing_id_and_starts_at", where: "((starts_at IS NOT NULL) AND ((state)::text = ANY ((ARRAY['pending'::character varying, 'accepted'::character varying])::text[])))"
    t.index ["listing_id", "state"], name: "index_listing_offers_on_listing_id_and_state"
    t.index ["listing_id"], name: "index_listing_offers_on_listing_id"
    t.index ["offerer_id"], name: "index_listing_offers_on_offerer_id"
    t.index ["ticket_date_id"], name: "index_listing_offers_on_ticket_date_id"
  end

  create_table "listing_lesson_media", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "listing_id", null: false
    t.bigint "media_attachment_id", null: false
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["listing_id", "position"], name: "index_listing_lesson_media_on_listing_id_and_position"
    t.index ["media_attachment_id"], name: "index_listing_lesson_media_on_media_attachment_id", unique: true
  end

  create_table "listing_photos", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "listing_id", null: false
    t.bigint "media_attachment_id", null: false
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
    t.string "variant_value"
    t.index ["listing_id", "position"], name: "index_listing_photos_on_listing_id_and_position"
    t.index ["listing_id"], name: "index_listing_photos_on_listing_id"
    t.index ["media_attachment_id"], name: "index_listing_photos_on_media_attachment_id", unique: true
  end

  create_table "listing_shop_sections", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "listing_shop_id", null: false
    t.string "name", null: false
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["listing_shop_id"], name: "index_listing_shop_sections_on_listing_shop_id"
  end

  create_table "listing_shops", force: :cascade do |t|
    t.text "about"
    t.bigint "account_id", null: false
    t.string "based_in"
    t.datetime "created_at", null: false
    t.text "description"
    t.string "enquiries", default: "mates", null: false
    t.text "handover"
    t.bigint "media_attachment_id"
    t.string "name", null: false
    t.text "payment"
    t.boolean "show_on_profile", default: false, null: false
    t.datetime "updated_at", null: false
    t.integer "visibility", default: 0, null: false
    t.boolean "quiet", default: false, null: false
    t.index ["account_id"], name: "index_listing_shops_on_account_id", unique: true
    t.index ["media_attachment_id"], name: "index_listing_shops_on_media_attachment_id"
    t.index ["visibility"], name: "index_listing_shops_on_visibility"
  end

  create_table "listing_ticket_dates", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "ends_at"
    t.bigint "event_id"
    t.bigint "listing_id", null: false
    t.string "place"
    t.integer "seats"
    t.datetime "starts_at", null: false
    t.datetime "updated_at", null: false
    t.index ["event_id"], name: "index_listing_ticket_dates_on_event_id"
    t.index ["listing_id"], name: "index_listing_ticket_dates_on_listing_id"
  end

  create_table "listings", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.boolean "announced", default: true, null: false
    t.string "availability", default: "available", null: false
    t.jsonb "booking", default: {}, null: false
    t.string "category", null: false
    t.datetime "closed_at"
    t.datetime "created_at", null: false
    t.text "description"
    t.string "enquiries"
    t.string "kind", default: "offer", null: false
    t.bigint "listing_shop_section_id"
    t.string "location"
    t.string "offering"
    t.boolean "ongoing", default: false, null: false
    t.jsonb "options", default: [], null: false
    t.integer "price_cents"
    t.string "price_currency", limit: 3
    t.integer "shop_position"
    t.string "slug", null: false
    t.string "state", default: "draft", null: false
    t.bigint "status_id"
    t.string "subcategory"
    t.string "ticket_url"
    t.string "title", limit: 200, null: false
    t.datetime "updated_at", null: false
    t.jsonb "variants", default: {}, null: false
    t.integer "visibility", default: 0, null: false
    t.string "price_type"
    t.string "price_unit"
    t.string "looking_for"
    t.string "where_mode"
    t.date "due_on"
    t.integer "spots", default: 1, null: false
    t.text "lesson_body"
    t.text "pay_details"
    t.boolean "quiet", default: false, null: false
    t.index ["account_id"], name: "index_listings_on_account_id"
    t.index ["category"], name: "index_listings_on_category"
    t.index ["closed_at"], name: "index_listings_on_closed_at", where: "(closed_at IS NOT NULL)"
    t.index ["kind"], name: "index_listings_on_kind"
    t.index ["listing_shop_section_id"], name: "index_listings_on_listing_shop_section_id"
    t.index ["slug"], name: "index_listings_on_slug", unique: true
    t.index ["state"], name: "index_listings_on_state"
    t.index ["status_id"], name: "index_listings_on_status_id", unique: true, where: "(status_id IS NOT NULL)"
    t.index ["visibility"], name: "index_listings_on_visibility"
  end

  create_table "lists", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.boolean "exclusive", default: false, null: false
    t.integer "replies_policy", default: 0, null: false
    t.string "title", default: "", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id"], name: "index_lists_on_account_id"
  end

  create_table "live_shares", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "anthemos_link_id", null: false
    t.datetime "created_at", null: false
    t.datetime "expires_at", null: false
    t.bigint "recipient_account_ids", default: [], null: false, array: true
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_live_shares_on_account_id"
    t.index ["anthemos_link_id"], name: "index_live_shares_on_anthemos_link_id"
    t.index ["recipient_account_ids"], name: "index_live_shares_on_recipient_account_ids", using: :gin
  end

  create_table "login_activities", force: :cascade do |t|
    t.string "authentication_method"
    t.datetime "created_at", precision: nil
    t.string "failure_reason"
    t.inet "ip"
    t.string "provider"
    t.boolean "success"
    t.string "user_agent"
    t.bigint "user_id", null: false
    t.index ["user_id"], name: "index_login_activities_on_user_id"
  end

  create_table "map_country_names", force: :cascade do |t|
    t.bigint "account_id"
    t.datetime "created_at", null: false
    t.string "folded", limit: 60, null: false
    t.string "name", limit: 60, null: false
    t.datetime "removed_at"
    t.bigint "removed_by_account_id"
    t.integer "shape_id"
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_map_country_names_on_account_id"
    t.index ["folded"], name: "index_map_country_names_on_folded", unique: true
    t.index ["removed_by_account_id"], name: "index_map_country_names_on_removed_by_account_id"
    t.index ["shape_id"], name: "index_map_country_names_on_shape_id"
  end

  create_table "map_place_kustodians", force: :cascade do |t|
    t.datetime "accepted_at"
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "invited_by_account_id"
    t.bigint "map_place_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_map_place_kustodians_on_account_id"
    t.index ["map_place_id", "account_id"], name: "index_map_place_kustodians_on_map_place_id_and_account_id", unique: true
  end

  create_table "map_places", force: :cascade do |t|
    t.bigint "account_id"
    t.text "address"
    t.datetime "created_at", null: false
    t.decimal "latitude", precision: 9, scale: 6, null: false
    t.decimal "longitude", precision: 9, scale: 6, null: false
    t.string "name", limit: 120, null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_map_places_on_account_id"
    t.index ["latitude", "longitude"], name: "index_map_places_on_latitude_and_longitude"
  end

  create_table "markers", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.bigint "last_read_id", default: 0, null: false
    t.integer "lock_version", default: 0, null: false
    t.string "timeline", default: "", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "user_id", null: false
    t.index ["user_id", "timeline"], name: "index_markers_on_user_id_and_timeline", unique: true
  end

  create_table "mate_tune_outs", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.string "korner_slug", null: false
    t.bigint "target_account_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "target_account_id", "korner_slug"], name: "index_mate_tune_outs_on_account_target_slug", unique: true
    t.index ["target_account_id"], name: "index_mate_tune_outs_on_target_account_id"
  end

  create_table "media_attachments", id: :bigint, default: -> { "timestamp_id('media_attachments'::text)" }, force: :cascade do |t|
    t.bigint "account_id"
    t.string "blurhash"
    t.datetime "created_at", precision: nil, null: false
    t.text "description"
    t.string "file_content_type"
    t.string "file_file_name"
    t.integer "file_file_size"
    t.json "file_meta"
    t.integer "file_storage_schema_version"
    t.datetime "file_updated_at", precision: nil
    t.integer "processing"
    t.string "remote_url", default: "", null: false
    t.bigint "scheduled_status_id"
    t.string "shortcode"
    t.bigint "status_id"
    t.string "thumbnail_content_type"
    t.string "thumbnail_file_name"
    t.integer "thumbnail_file_size"
    t.string "thumbnail_remote_url"
    t.datetime "thumbnail_updated_at", precision: nil
    t.integer "type", default: 0, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id", "status_id"], name: "index_media_attachments_on_account_id_and_status_id", order: { status_id: :desc }
    t.index ["scheduled_status_id"], name: "index_media_attachments_on_scheduled_status_id", where: "(scheduled_status_id IS NOT NULL)"
    t.index ["shortcode"], name: "index_media_attachments_on_shortcode", unique: true, opclass: :text_pattern_ops, where: "(shortcode IS NOT NULL)"
    t.index ["status_id"], name: "index_media_attachments_on_status_id"
  end

  create_table "media_tags", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "created_by_account_id", null: false
    t.bigint "media_attachment_id", null: false
    t.datetime "updated_at", null: false
    t.float "x", default: 0.5, null: false
    t.float "y", default: 0.5, null: false
    t.index ["account_id"], name: "index_media_tags_on_account_id"
    t.index ["created_by_account_id"], name: "index_media_tags_on_created_by_account_id"
    t.index ["media_attachment_id", "account_id"], name: "index_media_tags_on_media_attachment_id_and_account_id", unique: true
  end

  create_table "mentions", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.boolean "silent", default: false, null: false
    t.bigint "status_id", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id", "status_id"], name: "index_mentions_on_account_id_and_status_id", unique: true
    t.index ["status_id"], name: "index_mentions_on_status_id"
  end

  create_table "moment_froths", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "moment_id", null: false
    t.index ["account_id"], name: "index_moment_froths_on_account_id"
    t.index ["moment_id", "account_id"], name: "index_moment_froths_on_moment_id_and_account_id", unique: true
    t.index ["moment_id"], name: "index_moment_froths_on_moment_id"
  end

  create_table "moment_views", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "moment_id", null: false
    t.index ["account_id"], name: "index_moment_views_on_account_id"
    t.index ["moment_id", "account_id"], name: "index_moment_views_on_moment_id_and_account_id", unique: true
  end

  create_table "moments", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.text "caption"
    t.datetime "created_at", null: false
    t.datetime "expires_at", null: false
    t.bigint "krew_id"
    t.bigint "media_attachment_id"
    t.bigint "status_id"
    t.jsonb "text_overlays", default: [], null: false
    t.datetime "updated_at", null: false
    t.integer "views_count", default: 0, null: false
    t.integer "visibility", default: 1, null: false
    t.bigint "voice_media_attachment_id"
    t.index ["account_id"], name: "index_moments_on_account_id"
    t.index ["expires_at"], name: "index_moments_on_expires_at"
    t.index ["krew_id"], name: "index_moments_on_krew_id"
    t.index ["media_attachment_id"], name: "index_moments_on_media_attachment_id"
    t.index ["status_id"], name: "index_moments_on_status_id", unique: true, where: "(status_id IS NOT NULL)"
    t.index ["voice_media_attachment_id"], name: "index_moments_on_voice_media_attachment_id", where: "(voice_media_attachment_id IS NOT NULL)"
  end

  create_table "mutes", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "expires_at", precision: nil
    t.boolean "hide_notifications", default: true, null: false
    t.bigint "target_account_id", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id", "target_account_id"], name: "index_mutes_on_account_id_and_target_account_id", unique: true
    t.index ["target_account_id"], name: "index_mutes_on_target_account_id"
  end

  create_table "notification_permissions", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "from_account_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_notification_permissions_on_account_id"
    t.index ["from_account_id"], name: "index_notification_permissions_on_from_account_id"
  end

  create_table "notification_policies", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.integer "for_limited_accounts", default: 1, null: false
    t.integer "for_new_accounts", default: 0, null: false
    t.integer "for_not_followers", default: 0, null: false
    t.integer "for_not_following", default: 0, null: false
    t.integer "for_private_mentions", default: 1, null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_notification_policies_on_account_id", unique: true
  end

  create_table "notification_requests", id: :bigint, default: -> { "timestamp_id('notification_requests'::text)" }, force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "from_account_id", null: false
    t.bigint "last_status_id"
    t.bigint "notifications_count", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "from_account_id"], name: "index_notification_requests_on_account_id_and_from_account_id", unique: true
    t.index ["from_account_id"], name: "index_notification_requests_on_from_account_id"
    t.index ["last_status_id"], name: "index_notification_requests_on_last_status_id"
  end

  create_table "notifications", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "activity_id", null: false
    t.string "activity_type", null: false
    t.datetime "created_at", precision: nil, null: false
    t.boolean "filtered", default: false, null: false
    t.bigint "from_account_id", null: false
    t.string "group_key"
    t.string "type"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id", "group_key"], name: "index_notifications_on_account_id_and_group_key", where: "(group_key IS NOT NULL)"
    t.index ["account_id", "id", "type"], name: "index_notifications_on_account_id_and_id_and_type", order: { id: :desc }
    t.index ["account_id", "id", "type"], name: "index_notifications_on_filtered", order: { id: :desc }, where: "(filtered = false)"
    t.index ["activity_id", "activity_type"], name: "index_notifications_on_activity_id_and_activity_type"
    t.index ["from_account_id"], name: "index_notifications_on_from_account_id"
  end

  create_table "nudge_messages", force: :cascade do |t|
    t.text "body"
    t.datetime "created_at", null: false
    t.datetime "expires_at"
    t.bigint "in_reply_to_notification_id"
    t.bigint "media_attachment_id"
    t.bigint "notification_id", null: false
    t.datetime "read_at"
    t.datetime "updated_at", null: false
    t.bigint "voice_attachment_id"
    t.index ["in_reply_to_notification_id"], name: "index_nudge_messages_on_in_reply_to_notification_id"
    t.index ["media_attachment_id"], name: "index_nudge_messages_on_media_attachment_id"
    t.index ["notification_id"], name: "index_nudge_messages_on_notification_id"
    t.index ["voice_attachment_id"], name: "index_nudge_messages_on_voice_attachment_id"
  end

  create_table "nudge_reactions", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.string "emoji", limit: 32, null: false
    t.bigint "notification_id", null: false
    t.datetime "updated_at", null: false
    t.index ["notification_id", "account_id"], name: "index_nudge_reactions_on_notification_id_and_account_id", unique: true
  end

  create_table "nudges_conversation_memberships", force: :cascade do |t|
    t.datetime "accepted_at"
    t.bigint "account_id", null: false
    t.bigint "conversation_id", null: false
    t.datetime "created_at", null: false
    t.bigint "invited_by_account_id"
    t.datetime "joined_at", null: false
    t.bigint "last_read_event_id"
    t.bigint "last_read_message_id"
    t.boolean "muted", default: false, null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_nudges_conversation_memberships_on_account_id"
    t.index ["conversation_id", "account_id"], name: "index_nudges_convo_memberships_on_pair", unique: true
    t.index ["conversation_id"], name: "index_nudges_conversation_memberships_on_conversation_id"
  end

  create_table "nudges_conversation_messages", force: :cascade do |t|
    t.bigint "author_account_id", null: false
    t.text "body"
    t.bigint "conversation_id", null: false
    t.datetime "created_at", null: false
    t.datetime "deleted_at"
    t.datetime "expires_at"
    t.bigint "media_attachment_id"
    t.bigint "media_attachment_ids", default: [], null: false, array: true
    t.jsonb "reactions", default: [], null: false
    t.datetime "updated_at", null: false
    t.bigint "voice_attachment_id"
    t.index ["author_account_id"], name: "index_nudges_conversation_messages_on_author_account_id"
    t.index ["conversation_id", "id"], name: "index_nudges_msgs_on_convo_recency", order: { id: :desc }
    t.index ["conversation_id"], name: "index_nudges_conversation_messages_on_conversation_id"
    t.index ["deleted_at"], name: "index_nudges_conversation_messages_on_deleted_at", where: "(deleted_at IS NOT NULL)"
    t.index ["expires_at"], name: "index_nudges_conversation_messages_on_expires_at", where: "(expires_at IS NOT NULL)"
    t.index ["media_attachment_id"], name: "index_nudges_conversation_messages_on_media_attachment_id", where: "(media_attachment_id IS NOT NULL)"
    t.index ["media_attachment_ids"], name: "index_nudges_conversation_messages_on_media_attachment_ids", using: :gin
    t.index ["voice_attachment_id"], name: "index_nudges_conversation_messages_on_voice_attachment_id", where: "(voice_attachment_id IS NOT NULL)"
  end

  create_table "nudges_conversations", force: :cascade do |t|
    t.bigint "account_a_id"
    t.bigint "account_b_id"
    t.datetime "created_at", null: false
    t.datetime "expires_at"
    t.bigint "freethedream_project_id"
    t.string "kind", default: "mate", null: false
    t.bigint "krew_id"
    t.datetime "last_activity_at", null: false
    t.bigint "last_read_event_id_a"
    t.bigint "last_read_event_id_b"
    t.bigint "last_read_message_id_a"
    t.bigint "last_read_message_id_b"
    t.datetime "updated_at", null: false
    t.index ["account_a_id", "account_b_id"], name: "index_nudges_convos_on_mate_pair", unique: true, where: "(((kind)::text = 'mate'::text) AND (account_a_id IS NOT NULL) AND (account_b_id IS NOT NULL))"
    t.index ["account_a_id"], name: "index_nudges_conversations_on_account_a_id"
    t.index ["account_b_id"], name: "index_nudges_conversations_on_account_b_id"
    t.index ["expires_at"], name: "index_nudges_conversations_on_expires_at", where: "(expires_at IS NOT NULL)"
    t.index ["freethedream_project_id"], name: "index_nudges_convos_on_freethedream_project_id", unique: true, where: "(freethedream_project_id IS NOT NULL)"
    t.index ["krew_id"], name: "index_nudges_conversations_on_krew_id"
    t.index ["krew_id"], name: "index_nudges_convos_on_krew_id_unique", unique: true, where: "(krew_id IS NOT NULL)"
    t.index ["last_activity_at"], name: "index_nudges_conversations_on_last_activity_at", order: :desc
  end

  create_table "nudges_events", force: :cascade do |t|
    t.bigint "actor_account_id"
    t.bigint "conversation_id"
    t.datetime "created_at", null: false
    t.string "cta_label"
    t.string "cta_route"
    t.string "interaction", null: false
    t.bigint "recipient_account_id"
    t.datetime "seen_at"
    t.bigint "source_id"
    t.string "source_korner_slug", null: false
    t.string "source_type"
    t.integer "times", default: 1, null: false
    t.string "verb", null: false
    t.index ["actor_account_id"], name: "index_nudges_events_on_actor_account_id"
    t.index ["conversation_id", "created_at"], name: "index_nudges_events_on_convo_recency", order: { created_at: :desc }
    t.index ["conversation_id"], name: "index_nudges_events_on_conversation_id"
    t.index ["recipient_account_id", "created_at"], name: "index_nudges_events_on_recipient_recency", order: { created_at: :desc }, where: "(recipient_account_id IS NOT NULL)"
    t.index ["source_type", "source_id"], name: "index_nudges_events_on_source_ref", where: "((source_type IS NOT NULL) AND (source_id IS NOT NULL))"
  end

  create_table "nudges_relationships", force: :cascade do |t|
    t.bigint "account_a_id", null: false
    t.bigint "account_b_id", null: false
    t.datetime "created_at", null: false
    t.integer "last_milestone_hit", default: 0, null: false
    t.integer "message_count", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["account_a_id", "account_b_id"], name: "index_nudges_relationships_on_pair", unique: true
    t.index ["account_a_id"], name: "index_nudges_relationships_on_account_a_id"
    t.index ["account_b_id"], name: "index_nudges_relationships_on_account_b_id"
  end

  create_table "oauth_access_grants", force: :cascade do |t|
    t.bigint "application_id", null: false
    t.string "code_challenge"
    t.string "code_challenge_method"
    t.datetime "created_at", precision: nil, null: false
    t.integer "expires_in", null: false
    t.text "redirect_uri", null: false
    t.bigint "resource_owner_id", null: false
    t.datetime "revoked_at", precision: nil
    t.string "scopes"
    t.string "token", null: false
    t.index ["resource_owner_id"], name: "index_oauth_access_grants_on_resource_owner_id"
    t.index ["token"], name: "index_oauth_access_grants_on_token", unique: true
  end

  create_table "oauth_access_tokens", force: :cascade do |t|
    t.bigint "application_id"
    t.datetime "created_at", precision: nil, null: false
    t.integer "expires_in"
    t.datetime "last_used_at", precision: nil
    t.inet "last_used_ip"
    t.string "refresh_token"
    t.bigint "resource_owner_id"
    t.datetime "revoked_at", precision: nil
    t.string "scopes"
    t.string "token", null: false
    t.index ["refresh_token"], name: "index_oauth_access_tokens_on_refresh_token", unique: true, opclass: :text_pattern_ops, where: "(refresh_token IS NOT NULL)"
    t.index ["resource_owner_id"], name: "index_oauth_access_tokens_on_resource_owner_id", where: "(resource_owner_id IS NOT NULL)"
    t.index ["token"], name: "index_oauth_access_tokens_on_token", unique: true
  end

  create_table "oauth_applications", force: :cascade do |t|
    t.boolean "confidential", default: true, null: false
    t.datetime "created_at", precision: nil
    t.string "name", null: false
    t.bigint "owner_id"
    t.string "owner_type"
    t.text "post_logout_redirect_uris"
    t.text "redirect_uri", null: false
    t.string "scopes", default: "", null: false
    t.string "secret", null: false
    t.boolean "superapp", default: false, null: false
    t.string "uid", null: false
    t.datetime "updated_at", precision: nil
    t.string "website"
    t.index ["owner_id", "owner_type"], name: "index_oauth_applications_on_owner_id_and_owner_type"
    t.index ["superapp"], name: "index_oauth_applications_on_superapp", where: "(superapp = true)"
    t.index ["uid"], name: "index_oauth_applications_on_uid", unique: true
  end

  create_table "oauth_openid_requests", force: :cascade do |t|
    t.bigint "access_grant_id", null: false
    t.datetime "created_at", null: false
    t.string "nonce", null: false
    t.datetime "updated_at", null: false
    t.index ["access_grant_id"], name: "index_oauth_openid_requests_on_access_grant_id"
  end

  create_table "pghero_space_stats", force: :cascade do |t|
    t.datetime "captured_at", precision: nil
    t.text "database"
    t.text "relation"
    t.text "schema"
    t.bigint "size"
    t.index ["database", "captured_at"], name: "index_pghero_space_stats_on_database_and_captured_at"
  end

  create_table "phase_shares", force: :cascade do |t|
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.bigint "sharer_id", null: false
    t.bigint "viewer_id", null: false
    t.index ["sharer_id", "viewer_id"], name: "index_phase_shares_on_sharer_id_and_viewer_id", unique: true
    t.index ["viewer_id"], name: "index_phase_shares_on_viewer_id"
  end

  create_table "poll_votes", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.integer "choice", default: 0, null: false
    t.datetime "created_at", precision: nil, null: false
    t.bigint "poll_id", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "uri"
    t.index ["account_id"], name: "index_poll_votes_on_account_id"
    t.index ["poll_id"], name: "index_poll_votes_on_poll_id"
  end

  create_table "polls", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "cached_tallies", default: [], null: false, array: true
    t.datetime "created_at", precision: nil, null: false
    t.datetime "expires_at", precision: nil
    t.boolean "hide_totals", default: false, null: false
    t.datetime "last_fetched_at", precision: nil
    t.integer "lock_version", default: 0, null: false
    t.boolean "multiple", default: false, null: false
    t.string "options", default: [], null: false, array: true
    t.bigint "status_id", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "voters_count"
    t.bigint "votes_count", default: 0, null: false
    t.index ["account_id"], name: "index_polls_on_account_id"
    t.index ["status_id"], name: "index_polls_on_status_id"
  end

  create_table "presence_states", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "expires_at", null: false
    t.string "label"
    t.float "lat", null: false
    t.float "lng", null: false
    t.string "note"
    t.datetime "placed_at"
    t.integer "precision", default: 0, null: false
    t.integer "share_scope", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_presence_states_on_account_id", unique: true
    t.index ["expires_at"], name: "index_presence_states_on_expires_at"
  end

  create_table "preview_card_providers", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "domain", default: "", null: false
    t.string "icon_content_type"
    t.string "icon_file_name"
    t.bigint "icon_file_size"
    t.datetime "icon_updated_at", precision: nil
    t.datetime "requested_review_at", precision: nil
    t.datetime "reviewed_at", precision: nil
    t.boolean "trendable"
    t.datetime "updated_at", null: false
    t.index ["domain"], name: "index_preview_card_providers_on_domain", unique: true
  end

  create_table "preview_card_trends", force: :cascade do |t|
    t.boolean "allowed", default: false, null: false
    t.string "language"
    t.bigint "preview_card_id", null: false
    t.integer "rank", default: 0, null: false
    t.float "score", default: 0.0, null: false
    t.index ["preview_card_id"], name: "index_preview_card_trends_on_preview_card_id", unique: true
  end

  create_table "preview_cards", force: :cascade do |t|
    t.bigint "author_account_id"
    t.string "author_name", default: "", null: false
    t.string "author_url", default: "", null: false
    t.string "blurhash"
    t.datetime "created_at", precision: nil, null: false
    t.string "description", default: "", null: false
    t.string "embed_url", default: "", null: false
    t.integer "height", default: 0, null: false
    t.text "html", default: "", null: false
    t.string "image_content_type"
    t.string "image_description", default: "", null: false
    t.string "image_file_name"
    t.integer "image_file_size"
    t.integer "image_storage_schema_version"
    t.datetime "image_updated_at", precision: nil
    t.string "language"
    t.integer "link_type"
    t.float "max_score"
    t.datetime "max_score_at", precision: nil
    t.string "provider_name", default: "", null: false
    t.string "provider_url", default: "", null: false
    t.datetime "published_at"
    t.string "title", default: "", null: false
    t.boolean "trendable"
    t.integer "type", default: 0, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "url", default: "", null: false
    t.integer "width", default: 0, null: false
    t.index ["author_account_id"], name: "index_preview_cards_on_author_account_id", where: "(author_account_id IS NOT NULL)"
    t.index ["url"], name: "index_preview_cards_on_url", unique: true
  end

  create_table "preview_cards_statuses", primary_key: ["status_id", "preview_card_id"], force: :cascade do |t|
    t.bigint "preview_card_id", null: false
    t.bigint "status_id", null: false
    t.string "url"
  end

  create_table "profile_cards", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.text "body"
    t.string "card_type", null: false
    t.datetime "created_at", null: false
    t.integer "position", default: 0, null: false
    t.string "render", default: "block", null: false
    t.jsonb "settings", default: {}, null: false
    t.datetime "updated_at", null: false
    t.integer "visibility", default: 0, null: false
    t.boolean "visible", default: true, null: false
    t.index ["account_id", "card_type"], name: "index_profile_cards_on_account_id_and_card_type", unique: true
    t.index ["account_id", "position"], name: "index_profile_cards_on_account_id_and_position"
    t.index ["account_id"], name: "index_profile_cards_on_account_id"
  end

  create_table "profile_sections", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.integer "position", default: 0, null: false
    t.string "section_type", null: false
    t.jsonb "settings", default: {}, null: false
    t.string "title"
    t.datetime "updated_at", null: false
    t.integer "visibility", default: 0, null: false
    t.boolean "visible", default: true, null: false
    t.index ["account_id", "position"], name: "index_profile_sections_on_account_id_and_position"
    t.index ["account_id", "section_type"], name: "index_profile_sections_on_account_id_and_section_type"
    t.index ["account_id"], name: "index_profile_sections_on_account_id"
    t.index ["visibility"], name: "index_profile_sections_on_visibility"
  end

  create_table "proposal_attachments", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.string "file_content_type"
    t.string "file_file_name"
    t.bigint "file_file_size"
    t.datetime "file_updated_at"
    t.integer "kind", default: 0, null: false
    t.bigint "proposal_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_proposal_attachments_on_account_id"
    t.index ["proposal_id"], name: "index_proposal_attachments_on_proposal_id"
  end

  create_table "proposal_backings", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.integer "amount", null: false
    t.datetime "created_at", null: false
    t.bigint "proposal_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_proposal_backings_on_account_id"
    t.index ["proposal_id", "account_id"], name: "index_proposal_backings_on_proposal_id_and_account_id"
  end

  create_table "proposal_comments", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.bigint "parent_id"
    t.bigint "proposal_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_proposal_comments_on_account_id"
    t.index ["parent_id"], name: "index_proposal_comments_on_parent_id"
    t.index ["proposal_id"], name: "index_proposal_comments_on_proposal_id"
  end

  create_table "proposal_joins", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "proposal_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_proposal_joins_on_account_id"
    t.index ["proposal_id", "account_id"], name: "index_proposal_joins_on_proposal_id_and_account_id", unique: true
  end

  create_table "proposal_pull_requests", force: :cascade do |t|
    t.string "author_login"
    t.string "author_uid"
    t.datetime "created_at", null: false
    t.integer "number", null: false
    t.boolean "partial", default: false, null: false
    t.bigint "proposal_id", null: false
    t.string "release"
    t.datetime "shipped_at"
    t.integer "stage", default: 0, null: false
    t.string "title", default: "", null: false
    t.datetime "updated_at", null: false
    t.index ["number"], name: "index_proposal_pull_requests_on_number"
    t.index ["proposal_id", "number"], name: "index_proposal_pull_requests_on_proposal_id_and_number", unique: true
  end

  create_table "proposal_votes", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.integer "position", null: false
    t.bigint "proposal_id", null: false
    t.text "statement"
    t.string "title", limit: 80
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_proposal_votes_on_account_id"
    t.index ["proposal_id", "account_id"], name: "index_proposal_votes_on_proposal_id_and_account_id", unique: true
  end

  create_table "proposals", id: :bigint, default: -> { "timestamp_id('proposals'::text)" }, force: :cascade do |t|
    t.datetime "actioned_at"
    t.datetime "archived_at"
    t.text "body", null: false
    t.string "categories", default: [], array: true
    t.datetime "claimed_at"
    t.bigint "claimed_by_account_id"
    t.datetime "closes_at"
    t.datetime "created_at", null: false
    t.bigint "created_by_account_id", null: false
    t.integer "decision_type", default: 0, null: false
    t.bigint "discussion_status_id"
    t.integer "horizon"
    t.string "horizon_note"
    t.string "node_id"
    t.datetime "opens_at"
    t.integer "outcome"
    t.text "outcome_notes"
    t.bigint "parent_proposal_id"
    t.integer "proposal_type", default: 0, null: false
    t.integer "status", default: 1, null: false
    t.bigint "status_id"
    t.string "summary", limit: 500
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["categories"], name: "index_proposals_on_categories", using: :gin
    t.index ["claimed_by_account_id"], name: "index_proposals_on_claimed_by_account_id", where: "(claimed_by_account_id IS NOT NULL)"
    t.index ["created_by_account_id"], name: "index_proposals_on_created_by_account_id"
    t.index ["discussion_status_id"], name: "index_proposals_on_discussion_status_id"
    t.index ["node_id", "status"], name: "index_proposals_on_node_id_and_status"
    t.index ["parent_proposal_id"], name: "index_proposals_on_parent_proposal_id"
    t.index ["proposal_type"], name: "index_proposals_on_proposal_type"
    t.index ["status"], name: "index_proposals_on_status"
    t.index ["status_id"], name: "index_proposals_on_status_id", unique: true, where: "(status_id IS NOT NULL)"
  end

  create_table "question_seen_markers", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "question_id", null: false
    t.datetime "seen_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "question_id"], name: "index_question_seen_markers_on_pair", unique: true
    t.index ["question_id"], name: "index_question_seen_markers_on_question_id"
  end

  create_table "question_skips", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "question_id", null: false
    t.index ["account_id", "question_id"], name: "index_question_skips_on_pair", unique: true
    t.index ["account_id"], name: "index_question_skips_on_account_id"
    t.index ["question_id"], name: "index_question_skips_on_question_id"
  end

  create_table "questions", force: :cascade do |t|
    t.string "answer_format", default: "text", null: false
    t.datetime "archived_at"
    t.datetime "created_at", null: false
    t.bigint "created_by_account_id"
    t.bigint "freethedream_project_id"
    t.string "kind", default: "community", null: false
    t.bigint "krew_id"
    t.boolean "locked", default: false, null: false
    t.jsonb "mc_options", default: [], null: false
    t.text "prompt"
    t.string "seed_key"
    t.bigint "status_id"
    t.string "title", limit: 240, null: false
    t.datetime "updated_at", null: false
    t.index ["answer_format"], name: "index_questions_on_answer_format_nontext", where: "((answer_format)::text <> 'text'::text)"
    t.index ["archived_at"], name: "index_questions_on_archived_at", where: "(archived_at IS NOT NULL)"
    t.index ["created_by_account_id"], name: "index_questions_on_created_by_account_id"
    t.index ["freethedream_project_id"], name: "index_questions_on_freethedream_project_id", where: "(freethedream_project_id IS NOT NULL)"
    t.index ["kind"], name: "index_questions_on_kind", where: "((kind)::text <> 'community'::text)"
    t.index ["krew_id"], name: "index_questions_on_krew_id", where: "(krew_id IS NOT NULL)"
    t.index ["locked"], name: "index_questions_on_locked", where: "(locked = true)"
    t.index ["seed_key"], name: "index_questions_on_seed_key", unique: true, where: "(seed_key IS NOT NULL)"
    t.index ["status_id"], name: "index_questions_on_status_id", unique: true, where: "(status_id IS NOT NULL)"
  end

  create_table "quotes", id: :bigint, default: -> { "timestamp_id('quotes'::text)" }, force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "activity_uri"
    t.string "approval_uri"
    t.datetime "created_at", null: false
    t.boolean "legacy", default: false, null: false
    t.bigint "quoted_account_id"
    t.bigint "quoted_status_id"
    t.integer "state", default: 0, null: false
    t.bigint "status_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "quoted_account_id", "id"], name: "index_quotes_on_account_id_and_quoted_account_id_and_id"
    t.index ["activity_uri"], name: "index_quotes_on_activity_uri", unique: true, where: "(activity_uri IS NOT NULL)"
    t.index ["approval_uri"], name: "index_quotes_on_approval_uri", where: "(approval_uri IS NOT NULL)"
    t.index ["quoted_account_id"], name: "index_quotes_on_quoted_account_id"
    t.index ["quoted_status_id", "id"], name: "index_quotes_on_quoted_status_id_and_id"
    t.index ["status_id"], name: "index_quotes_on_status_id", unique: true
  end

  create_table "record_krews", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "korner_slug", null: false
    t.bigint "krew_id", null: false
    t.bigint "record_id", null: false
    t.datetime "updated_at", null: false
    t.index ["korner_slug", "record_id", "krew_id"], name: "index_record_krews_on_record_and_krew", unique: true
    t.index ["krew_id"], name: "index_record_krews_on_krew_id"
  end

  create_table "record_people", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.boolean "excluded", default: false, null: false
    t.string "korner_slug", null: false
    t.bigint "record_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_record_people_on_account_id"
    t.index ["korner_slug", "record_id", "account_id"], name: "index_record_people_on_record_and_account", unique: true
  end

  create_table "relationship_severance_events", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.boolean "purged", default: false, null: false
    t.string "target_name", null: false
    t.integer "type", null: false
    t.datetime "updated_at", null: false
    t.index ["type", "target_name"], name: "index_relationship_severance_events_on_type_and_target_name"
  end

  create_table "relays", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.string "follow_activity_id"
    t.string "inbox_url", default: "", null: false
    t.integer "state", default: 0, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "report_notes", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.text "content", null: false
    t.datetime "created_at", precision: nil, null: false
    t.bigint "report_id", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id"], name: "index_report_notes_on_account_id"
    t.index ["report_id"], name: "index_report_notes_on_report_id"
  end

  create_table "reports", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "action_taken_at", precision: nil
    t.bigint "action_taken_by_account_id"
    t.bigint "application_id"
    t.bigint "assigned_account_id"
    t.integer "category", default: 0, null: false
    t.text "comment", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.boolean "forwarded"
    t.bigint "rule_ids", array: true
    t.bigint "status_ids", default: [], null: false, array: true
    t.bigint "target_account_id", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "uri"
    t.index ["account_id"], name: "index_reports_on_account_id"
    t.index ["action_taken_by_account_id"], name: "index_reports_on_action_taken_by_account_id", where: "(action_taken_by_account_id IS NOT NULL)"
    t.index ["assigned_account_id"], name: "index_reports_on_assigned_account_id", where: "(assigned_account_id IS NOT NULL)"
    t.index ["target_account_id"], name: "index_reports_on_target_account_id"
  end

  create_table "roses", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "from_account_id", null: false
    t.date "sent_on", null: false
    t.bigint "to_account_id", null: false
    t.datetime "updated_at", null: false
    t.index ["from_account_id", "to_account_id", "sent_on"], name: "index_roses_on_pair_and_day", unique: true
    t.index ["to_account_id", "sent_on"], name: "index_roses_on_recipient_and_day"
  end

  create_table "rule_translations", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "hint", default: "", null: false
    t.string "language", null: false
    t.bigint "rule_id", null: false
    t.text "text", default: "", null: false
    t.datetime "updated_at", null: false
    t.index ["rule_id", "language"], name: "index_rule_translations_on_rule_id_and_language", unique: true
  end

  create_table "rules", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.datetime "deleted_at", precision: nil
    t.text "hint", default: "", null: false
    t.integer "priority", default: 0, null: false
    t.text "text", default: "", null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "scheduled_statuses", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.jsonb "params"
    t.datetime "scheduled_at", precision: nil
    t.index ["account_id"], name: "index_scheduled_statuses_on_account_id"
    t.index ["scheduled_at"], name: "index_scheduled_statuses_on_scheduled_at"
  end

  create_table "session_activations", force: :cascade do |t|
    t.bigint "access_token_id"
    t.datetime "created_at", precision: nil, null: false
    t.inet "ip"
    t.string "session_id", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "user_agent", default: "", null: false
    t.bigint "user_id", null: false
    t.bigint "web_push_subscription_id"
    t.index ["access_token_id"], name: "index_session_activations_on_access_token_id"
    t.index ["session_id"], name: "index_session_activations_on_session_id", unique: true
    t.index ["user_id"], name: "index_session_activations_on_user_id"
  end

  create_table "settings", force: :cascade do |t|
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.text "value"
    t.string "var", null: false
    t.index ["var"], name: "index_settings_on_var", unique: true
  end

  create_table "severed_relationships", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "direction", null: false
    t.string "languages", array: true
    t.bigint "local_account_id", null: false
    t.boolean "notify"
    t.bigint "relationship_severance_event_id", null: false
    t.bigint "remote_account_id", null: false
    t.boolean "show_reblogs"
    t.datetime "updated_at", null: false
    t.index ["local_account_id", "relationship_severance_event_id"], name: "index_severed_relationships_on_local_account_and_event"
    t.index ["relationship_severance_event_id", "local_account_id", "direction", "remote_account_id"], name: "index_severed_relationships_on_unique_tuples", unique: true
    t.index ["remote_account_id"], name: "index_severed_relationships_on_remote_account_id"
  end

  create_table "site_uploads", force: :cascade do |t|
    t.string "blurhash"
    t.datetime "created_at", precision: nil, null: false
    t.string "file_content_type"
    t.string "file_file_name"
    t.integer "file_file_size"
    t.datetime "file_updated_at", precision: nil
    t.json "meta"
    t.datetime "updated_at", precision: nil, null: false
    t.string "var", default: "", null: false
    t.index ["var"], name: "index_site_uploads_on_var", unique: true
  end

  create_table "software_updates", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "release_notes", default: "", null: false
    t.integer "type", default: 0, null: false
    t.datetime "updated_at", null: false
    t.boolean "urgent", default: false, null: false
    t.string "version", null: false
    t.index ["version"], name: "index_software_updates_on_version", unique: true
  end

  create_table "status_audience_exclusions", id: false, force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "status_id", null: false
    t.index ["account_id"], name: "index_status_audience_exclusions_on_account_id"
    t.index ["status_id", "account_id"], name: "index_status_audience_exclusions_uniq", unique: true
  end

  create_table "status_audience_grants", id: false, force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "status_id", null: false
    t.index ["account_id"], name: "index_status_audience_grants_on_account_id"
    t.index ["status_id", "account_id"], name: "index_status_audience_grants_uniq", unique: true
  end

  create_table "status_edits", force: :cascade do |t|
    t.bigint "account_id"
    t.datetime "created_at", null: false
    t.text "media_descriptions", array: true
    t.bigint "ordered_media_attachment_ids", array: true
    t.string "poll_options", array: true
    t.bigint "quote_id"
    t.boolean "sensitive"
    t.text "spoiler_text", default: "", null: false
    t.bigint "status_id", null: false
    t.text "text", default: "", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_status_edits_on_account_id"
    t.index ["status_id"], name: "index_status_edits_on_status_id"
  end

  create_table "status_pins", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.bigint "status_id", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id", "status_id"], name: "index_status_pins_on_account_id_and_status_id", unique: true
    t.index ["status_id"], name: "index_status_pins_on_status_id"
  end

  create_table "status_stats", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.bigint "favourites_count", default: 0, null: false
    t.bigint "quotes_count", default: 0, null: false
    t.bigint "reblogs_count", default: 0, null: false
    t.bigint "replies_count", default: 0, null: false
    t.bigint "status_id", null: false
    t.bigint "untrusted_favourites_count"
    t.bigint "untrusted_reblogs_count"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["status_id"], name: "index_status_stats_on_status_id", unique: true
  end

  create_table "status_trends", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.boolean "allowed", default: false, null: false
    t.string "language"
    t.integer "rank", default: 0, null: false
    t.float "score", default: 0.0, null: false
    t.bigint "status_id", null: false
    t.index ["account_id"], name: "index_status_trends_on_account_id"
    t.index ["status_id"], name: "index_status_trends_on_status_id", unique: true
  end

  create_table "statuses", id: :bigint, default: -> { "timestamp_id('statuses'::text)" }, force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "application_id"
    t.datetime "comment_removed_at"
    t.bigint "conversation_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "deleted_at", precision: nil
    t.datetime "edited_at", precision: nil
    t.datetime "fetched_replies_at"
    t.bigint "in_reply_to_account_id"
    t.bigint "in_reply_to_id"
    t.string "language"
    t.boolean "local"
    t.bigint "ordered_media_attachment_ids", array: true
    t.bigint "poll_id"
    t.integer "post_type", default: 0, null: false
    t.bigint "profile_account_id"
    t.integer "quote_approval_policy", default: 0, null: false
    t.bigint "reblog_of_id"
    t.boolean "reply", default: false, null: false
    t.boolean "sensitive", default: false, null: false
    t.string "source_korner"
    t.text "spoiler_text", default: "", null: false
    t.text "text", default: "", null: false
    t.boolean "trendable"
    t.datetime "updated_at", precision: nil, null: false
    t.string "uri"
    t.string "url"
    t.integer "visibility", default: 0, null: false
    t.index ["account_id", "id", "visibility", "updated_at"], name: "index_statuses_20190820", order: { id: :desc }, where: "(deleted_at IS NULL)"
    t.index ["account_id"], name: "index_statuses_on_account_id"
    t.index ["conversation_id"], name: "index_statuses_on_conversation_id"
    t.index ["deleted_at"], name: "index_statuses_on_deleted_at", where: "(deleted_at IS NOT NULL)"
    t.index ["id", "account_id"], name: "index_statuses_local_20190824", order: { id: :desc }, where: "((local OR (uri IS NULL)) AND (deleted_at IS NULL) AND (visibility = 0) AND (reblog_of_id IS NULL) AND ((NOT reply) OR (in_reply_to_account_id = account_id)))"
    t.index ["id", "language", "account_id"], name: "index_statuses_public_20250129", order: { id: :desc }, where: "((deleted_at IS NULL) AND (visibility = 0) AND (reblog_of_id IS NULL) AND ((NOT reply) OR (in_reply_to_account_id = account_id)))"
    t.index ["in_reply_to_account_id"], name: "index_statuses_on_in_reply_to_account_id", where: "(in_reply_to_account_id IS NOT NULL)"
    t.index ["in_reply_to_id"], name: "index_statuses_on_in_reply_to_id", where: "(in_reply_to_id IS NOT NULL)"
    t.index ["post_type"], name: "index_statuses_on_post_type", where: "(post_type <> 0)"
    t.index ["profile_account_id"], name: "index_statuses_on_profile_account_id", where: "(profile_account_id IS NOT NULL)"
    t.index ["reblog_of_id", "account_id"], name: "index_statuses_on_reblog_of_id_and_account_id"
    t.index ["source_korner"], name: "index_statuses_on_source_korner"
    t.index ["uri"], name: "index_statuses_on_uri", unique: true, opclass: :text_pattern_ops, where: "(uri IS NOT NULL)"
  end

  create_table "statuses_krews", id: false, force: :cascade do |t|
    t.bigint "krew_id", null: false
    t.bigint "status_id", null: false
    t.index ["krew_id"], name: "index_statuses_krews_on_krew_id"
    t.index ["status_id", "krew_id"], name: "index_statuses_krews_on_status_id_and_krew_id", unique: true
    t.index ["status_id"], name: "index_statuses_krews_on_status_id"
  end

  create_table "statuses_tags", primary_key: ["tag_id", "status_id"], force: :cascade do |t|
    t.bigint "status_id", null: false
    t.bigint "tag_id", null: false
    t.index ["status_id"], name: "index_statuses_tags_on_status_id"
  end

  create_table "tag_follows", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "tag_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "tag_id"], name: "index_tag_follows_on_account_id_and_tag_id", unique: true
    t.index ["tag_id"], name: "index_tag_follows_on_tag_id"
  end

  create_table "tag_trends", force: :cascade do |t|
    t.boolean "allowed", default: false, null: false
    t.string "language", default: "", null: false
    t.integer "rank", default: 0, null: false
    t.float "score", default: 0.0, null: false
    t.bigint "tag_id", null: false
    t.index ["tag_id", "language"], name: "index_tag_trends_on_tag_id_and_language", unique: true
  end

  create_table "tags", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.boolean "curated", default: false, null: false
    t.string "display_name"
    t.datetime "last_status_at", precision: nil
    t.boolean "listable"
    t.float "max_score"
    t.datetime "max_score_at", precision: nil
    t.string "name", default: "", null: false
    t.datetime "requested_review_at", precision: nil
    t.datetime "reviewed_at", precision: nil
    t.boolean "trendable"
    t.datetime "updated_at", precision: nil, null: false
    t.boolean "usable"
    t.index "lower((name)::text) text_pattern_ops", name: "index_tags_on_name_lower_btree", unique: true
    t.index ["curated"], name: "index_tags_on_curated", where: "(curated = true)"
  end

  create_table "tasks", force: :cascade do |t|
    t.bigint "assigned_to_account_id"
    t.datetime "created_at", null: false
    t.text "description"
    t.integer "effort_estimate"
    t.bigint "proposal_id", null: false
    t.string "skill_tag"
    t.integer "status", default: 0, null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["assigned_to_account_id"], name: "index_tasks_on_assigned_to_account_id"
    t.index ["proposal_id"], name: "index_tasks_on_proposal_id"
  end

  create_table "token_accruals", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.bigint "micro", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_token_accruals_on_account_id", unique: true
  end

  create_table "token_balances", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.integer "balance", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_token_balances_on_account_id", unique: true
  end

  create_table "token_releases", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "holders", null: false
    t.bigint "pool_micro", null: false
    t.date "released_on", null: false
    t.bigint "through_transaction_id", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["released_on"], name: "index_token_releases_on_released_on", unique: true
  end

  create_table "token_transactions", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.integer "amount", null: false
    t.datetime "created_at", null: false
    t.integer "kind", null: false
    t.bigint "proposal_id"
    t.index ["account_id"], name: "index_token_transactions_on_account_id"
    t.index ["proposal_id"], name: "index_token_transactions_on_proposal_id"
  end

  create_table "tombstones", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.boolean "by_moderator"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "uri", null: false
    t.index ["account_id"], name: "index_tombstones_on_account_id"
    t.index ["uri"], name: "index_tombstones_on_uri"
  end

  create_table "treks", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.integer "activity_type", default: 0, null: false
    t.datetime "created_at", null: false
    t.integer "distance_m", default: 0, null: false
    t.integer "elevation_gain"
    t.boolean "has_route", default: false, null: false
    t.string "label"
    t.integer "moving_sec", default: 0, null: false
    t.integer "pace_seconds"
    t.datetime "recorded_at", null: false
    t.jsonb "route"
    t.float "speed_kmh"
    t.integer "state", default: 0, null: false
    t.bigint "status_id"
    t.string "title", default: "", null: false
    t.integer "trimmed_m", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "recorded_at"], name: "index_treks_on_account_and_recorded_desc", order: { recorded_at: :desc }
    t.index ["account_id"], name: "index_treks_on_account_id"
    t.index ["status_id"], name: "index_treks_on_status_id"
  end

  create_table "unavailable_domains", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.string "domain", default: "", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["domain"], name: "index_unavailable_domains_on_domain", unique: true
  end

  create_table "user_hub_orders", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.string "korner_slug", null: false
    t.integer "position", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "korner_slug"], name: "index_user_hub_orders_on_account_id_and_korner_slug", unique: true
    t.index ["account_id", "position"], name: "index_user_hub_orders_on_account_id_and_position"
    t.index ["account_id"], name: "index_user_hub_orders_on_account_id"
  end

  create_table "user_invite_requests", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.text "text"
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "user_id", null: false
    t.index ["user_id"], name: "index_user_invite_requests_on_user_id"
  end

  create_table "user_korner_settings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "korner_slug", null: false
    t.boolean "push_enabled", default: true, null: false
    t.jsonb "push_preferences", default: {}, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.jsonb "values", default: {}, null: false
    t.index ["user_id", "korner_slug"], name: "index_user_korner_settings_on_user_id_and_korner_slug", unique: true
    t.index ["user_id"], name: "index_user_korner_settings_on_user_id"
  end

  create_table "user_roles", force: :cascade do |t|
    t.string "color", default: "", null: false
    t.datetime "created_at", null: false
    t.boolean "highlighted", default: false, null: false
    t.string "name", default: "", null: false
    t.bigint "permissions", default: 0, null: false
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
  end

  create_table "username_blocks", force: :cascade do |t|
    t.boolean "allow_with_approval", default: false, null: false
    t.datetime "created_at", null: false
    t.boolean "exact", default: false, null: false
    t.string "normalized_username", null: false
    t.datetime "updated_at", null: false
    t.string "username", null: false
    t.index "lower((username)::text)", name: "index_username_blocks_on_username_lower_btree", unique: true
    t.index ["normalized_username"], name: "index_username_blocks_on_normalized_username"
  end

  create_table "users", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "age_verified_at"
    t.boolean "approved", default: true, null: false
    t.string "chosen_languages", array: true
    t.datetime "confirmation_sent_at", precision: nil
    t.string "confirmation_token"
    t.datetime "confirmed_at", precision: nil
    t.integer "consumed_timestep"
    t.datetime "created_at", precision: nil, null: false
    t.bigint "created_by_application_id"
    t.datetime "current_sign_in_at", precision: nil
    t.boolean "disabled", default: false, null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.bigint "invite_id"
    t.datetime "last_emailed_at", precision: nil
    t.datetime "last_sign_in_at", precision: nil
    t.string "locale"
    t.string "otp_backup_codes", array: true
    t.boolean "otp_required_for_login", default: false, null: false
    t.string "otp_secret"
    t.datetime "reset_password_sent_at", precision: nil
    t.string "reset_password_token"
    t.bigint "role_id"
    t.text "settings"
    t.integer "sign_in_count", default: 0, null: false
    t.string "sign_in_token"
    t.datetime "sign_in_token_sent_at", precision: nil
    t.inet "sign_up_ip"
    t.boolean "skip_sign_in_token"
    t.datetime "thresholds_agreed_at"
    t.integer "thresholds_version"
    t.string "time_zone"
    t.string "unconfirmed_email"
    t.datetime "updated_at", precision: nil, null: false
    t.string "webauthn_id"
    t.index ["account_id"], name: "index_users_on_account_id"
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["created_by_application_id"], name: "index_users_on_created_by_application_id", where: "(created_by_application_id IS NOT NULL)"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true, opclass: :text_pattern_ops, where: "(reset_password_token IS NOT NULL)"
    t.index ["role_id"], name: "index_users_on_role_id", where: "(role_id IS NOT NULL)"
    t.index ["unconfirmed_email"], name: "index_users_on_unconfirmed_email", where: "(unconfirmed_email IS NOT NULL)"
  end

  create_table "wachuneed_brand_backings", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "wachuneed_brand_id", null: false
    t.index ["account_id"], name: "index_wachuneed_brand_backings_on_account_id"
    t.index ["wachuneed_brand_id", "account_id"], name: "index_wachuneed_brand_backings_on_brand_and_account", unique: true
  end

  create_table "wachuneed_brands", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "category"
    t.datetime "created_at", null: false
    t.datetime "listed_at"
    t.bigint "media_attachment_id"
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.string "url", null: false
    t.text "why", null: false
    t.string "slug", null: false
    t.index "lower((name)::text)", name: "index_wachuneed_brands_on_lower_name", unique: true
    t.index ["account_id"], name: "index_wachuneed_brands_on_account_id"
    t.index ["media_attachment_id"], name: "index_wachuneed_brands_on_media_attachment_id"
    t.index ["slug"], name: "index_wachuneed_brands_on_slug", unique: true
  end

  create_table "web_push_subscriptions", force: :cascade do |t|
    t.bigint "access_token_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.json "data"
    t.string "endpoint", null: false
    t.string "key_auth", null: false
    t.string "key_p256dh", null: false
    t.boolean "standard", default: false, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "user_id", null: false
    t.index ["access_token_id"], name: "index_web_push_subscriptions_on_access_token_id", where: "(access_token_id IS NOT NULL)"
    t.index ["user_id"], name: "index_web_push_subscriptions_on_user_id"
  end

  create_table "web_settings", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.json "data"
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "user_id", null: false
    t.index ["user_id"], name: "index_web_settings_on_user_id", unique: true
  end

  create_table "webauthn_credentials", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.string "external_id", null: false
    t.string "nickname", null: false
    t.string "public_key", null: false
    t.bigint "sign_count", default: 0, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "user_id"
    t.index ["external_id"], name: "index_webauthn_credentials_on_external_id", unique: true
    t.index ["user_id", "nickname"], name: "index_webauthn_credentials_on_user_id_and_nickname", unique: true
  end

  create_table "webhooks", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.boolean "enabled", default: true, null: false
    t.string "events", default: [], null: false, array: true
    t.string "secret", default: "", null: false
    t.text "template"
    t.datetime "updated_at", null: false
    t.string "url", null: false
    t.index ["url"], name: "index_webhooks_on_url", unique: true
  end

  add_foreign_key "account_aliases", "accounts", on_delete: :cascade
  add_foreign_key "account_conversations", "accounts", on_delete: :cascade
  add_foreign_key "account_conversations", "conversations", on_delete: :cascade
  add_foreign_key "account_deletion_requests", "accounts", on_delete: :cascade
  add_foreign_key "account_domain_blocks", "accounts", name: "fk_206c6029bd", on_delete: :cascade
  add_foreign_key "account_migrations", "accounts", column: "target_account_id", on_delete: :nullify
  add_foreign_key "account_migrations", "accounts", on_delete: :cascade
  add_foreign_key "account_moderation_notes", "accounts", column: "target_account_id", on_delete: :cascade
  add_foreign_key "account_moderation_notes", "accounts", on_delete: :cascade
  add_foreign_key "account_notes", "accounts", column: "target_account_id", on_delete: :cascade
  add_foreign_key "account_notes", "accounts", on_delete: :cascade
  add_foreign_key "account_pins", "accounts", column: "target_account_id", on_delete: :cascade
  add_foreign_key "account_pins", "accounts", on_delete: :cascade
  add_foreign_key "account_relationship_severance_events", "accounts", on_delete: :cascade
  add_foreign_key "account_relationship_severance_events", "relationship_severance_events", on_delete: :cascade
  add_foreign_key "account_stats", "accounts", on_delete: :cascade
  add_foreign_key "account_statuses_cleanup_policies", "accounts", on_delete: :cascade
  add_foreign_key "account_verifications", "accounts", column: "verified_account_id", on_delete: :cascade
  add_foreign_key "account_verifications", "accounts", column: "verifier_account_id", on_delete: :cascade
  add_foreign_key "account_verifications", "in_person_bumps", on_delete: :cascade
  add_foreign_key "account_warnings", "accounts", column: "target_account_id", on_delete: :cascade
  add_foreign_key "account_warnings", "accounts", on_delete: :nullify
  add_foreign_key "account_warnings", "reports", on_delete: :cascade
  add_foreign_key "accounts", "accounts", column: "moved_to_account_id", on_delete: :nullify
  add_foreign_key "admin_action_logs", "accounts", on_delete: :cascade
  add_foreign_key "album_contribution_requests", "accounts", on_delete: :cascade
  add_foreign_key "album_contribution_requests", "albums", on_delete: :cascade
  add_foreign_key "album_contributors", "accounts", on_delete: :cascade
  add_foreign_key "album_contributors", "albums", on_delete: :cascade
  add_foreign_key "album_drafts", "accounts", on_delete: :cascade
  add_foreign_key "album_krews", "albums", on_delete: :cascade
  add_foreign_key "album_krews", "krews", on_delete: :cascade
  add_foreign_key "album_photo_batches", "accounts", on_delete: :cascade
  add_foreign_key "album_photo_batches", "albums", on_delete: :cascade
  add_foreign_key "album_photo_batches", "statuses", on_delete: :nullify
  add_foreign_key "album_photos", "accounts", column: "contributor_id", on_delete: :cascade
  add_foreign_key "album_photos", "albums", on_delete: :cascade
  add_foreign_key "album_photos", "media_attachments", on_delete: :nullify
  add_foreign_key "album_viewers", "accounts", on_delete: :cascade
  add_foreign_key "album_viewers", "albums", on_delete: :cascade
  add_foreign_key "albums", "accounts", column: "owner_id", on_delete: :cascade
  add_foreign_key "albums", "krews", on_delete: :nullify, validate: false
  add_foreign_key "albums", "media_attachments", column: "cover_media_attachment_id", on_delete: :nullify
  add_foreign_key "albums", "statuses", on_delete: :nullify
  add_foreign_key "announcement_mutes", "accounts", on_delete: :cascade
  add_foreign_key "announcement_mutes", "announcements", on_delete: :cascade
  add_foreign_key "announcement_reactions", "accounts", on_delete: :cascade
  add_foreign_key "announcement_reactions", "announcements", on_delete: :cascade
  add_foreign_key "announcement_reactions", "custom_emojis", on_delete: :cascade
  add_foreign_key "answers", "accounts", on_delete: :cascade
  add_foreign_key "answers", "questions", on_delete: :cascade
  add_foreign_key "anthemos_asks", "accounts", on_delete: :cascade
  add_foreign_key "anthemos_asks", "anthemos_links", on_delete: :nullify
  add_foreign_key "anthemos_links", "accounts", on_delete: :cascade
  add_foreign_key "appeals", "account_warnings", on_delete: :cascade
  add_foreign_key "appeals", "accounts", column: "approved_by_account_id", on_delete: :nullify
  add_foreign_key "appeals", "accounts", column: "rejected_by_account_id", on_delete: :nullify
  add_foreign_key "appeals", "accounts", on_delete: :cascade
  add_foreign_key "art_piece_photos", "art_pieces", on_delete: :cascade
  add_foreign_key "art_piece_photos", "media_attachments", on_delete: :nullify
  add_foreign_key "art_pieces", "accounts", column: "owner_id", on_delete: :cascade
  add_foreign_key "art_pieces", "media_attachments", column: "cover_media_attachment_id", on_delete: :nullify
  add_foreign_key "art_pieces", "statuses", on_delete: :nullify
  add_foreign_key "art_portfolios", "accounts", on_delete: :cascade
  add_foreign_key "backups", "users", on_delete: :nullify
  add_foreign_key "blocks", "accounts", column: "target_account_id", name: "fk_9571bfabc1", on_delete: :cascade
  add_foreign_key "blocks", "accounts", name: "fk_4269e03e65", on_delete: :cascade
  add_foreign_key "bookmarks", "accounts", on_delete: :cascade
  add_foreign_key "bookmarks", "statuses", on_delete: :cascade
  add_foreign_key "booth_live_moments", "accounts", on_delete: :cascade
  add_foreign_key "booth_live_moments", "booth_lives", column: "booth_live_id", on_delete: :cascade
  add_foreign_key "booth_live_reminders", "accounts", on_delete: :cascade
  add_foreign_key "booth_live_reminders", "booth_lives", column: "booth_live_id", on_delete: :cascade
  add_foreign_key "booth_lives", "accounts", on_delete: :cascade
  add_foreign_key "booth_lives", "booth_sets", on_delete: :nullify, validate: false
  add_foreign_key "booth_sample_packs", "accounts", on_delete: :cascade
  add_foreign_key "booth_sample_packs", "media_attachments", column: "cover_attachment_id", on_delete: :restrict
  add_foreign_key "booth_sample_requests", "accounts", on_delete: :cascade
  add_foreign_key "booth_sample_requests", "booth_samples", on_delete: :cascade
  add_foreign_key "booth_samples", "accounts", on_delete: :cascade
  add_foreign_key "booth_samples", "booth_sample_packs", on_delete: :cascade
  add_foreign_key "booth_samples", "media_attachments", column: "audio_attachment_id", on_delete: :restrict
  add_foreign_key "booth_set_artists", "accounts", on_delete: :cascade
  add_foreign_key "booth_set_artists", "booth_sets", on_delete: :cascade
  add_foreign_key "booth_set_samples", "booth_samples", on_delete: :cascade
  add_foreign_key "booth_set_samples", "booth_sets", on_delete: :cascade
  add_foreign_key "booth_set_saves", "accounts", on_delete: :cascade
  add_foreign_key "booth_set_saves", "booth_sets", on_delete: :cascade
  add_foreign_key "booth_set_tracks", "booth_sets", on_delete: :cascade
  add_foreign_key "booth_set_tracks", "media_attachments", column: "audio_attachment_id", on_delete: :restrict
  add_foreign_key "booth_sets", "accounts", on_delete: :cascade
  add_foreign_key "booth_sets", "media_attachments", column: "audio_attachment_id", on_delete: :restrict
  add_foreign_key "booth_sets", "media_attachments", column: "cover_attachment_id", on_delete: :restrict
  add_foreign_key "booth_shoutouts", "accounts", on_delete: :cascade
  add_foreign_key "booth_shoutouts", "booth_set_tracks", on_delete: :nullify, validate: false
  add_foreign_key "booth_shoutouts", "booth_sets", on_delete: :cascade
  add_foreign_key "budget_items", "proposals", on_delete: :cascade, validate: false
  add_foreign_key "bulk_import_rows", "bulk_imports", on_delete: :cascade
  add_foreign_key "bulk_imports", "accounts", on_delete: :cascade
  add_foreign_key "call_recordings", "accounts", column: "started_by_account_id", on_delete: :nullify
  add_foreign_key "call_recordings", "booth_lives", column: "booth_live_id", on_delete: :cascade
  add_foreign_key "call_recordings", "call_recordings", column: "pair_id", on_delete: :nullify, validate: false
  add_foreign_key "call_recordings", "huddle_sessions", on_delete: :cascade
  add_foreign_key "canonical_email_blocks", "accounts", column: "reference_account_id", on_delete: :cascade
  add_foreign_key "challenge_conditions", "proposal_votes", on_delete: :cascade, validate: false
  add_foreign_key "challenge_responses", "accounts", on_delete: :cascade, validate: false
  add_foreign_key "challenge_responses", "challenge_conditions", on_delete: :cascade, validate: false
  add_foreign_key "chronicle_pictures", "chronicles", on_delete: :cascade
  add_foreign_key "chronicle_pictures", "media_attachments", on_delete: :cascade
  add_foreign_key "chronicle_series", "accounts", column: "owner_id", on_delete: :cascade
  add_foreign_key "chronicle_series", "media_attachments", column: "cover_media_attachment_id", on_delete: :nullify
  add_foreign_key "chronicles", "accounts", column: "owner_id", on_delete: :cascade
  add_foreign_key "chronicles", "chronicle_series", column: "series_id", on_delete: :nullify, validate: false
  add_foreign_key "chronicles", "media_attachments", column: "cover_media_attachment_id", on_delete: :nullify
  add_foreign_key "chronicles", "statuses", on_delete: :nullify
  add_foreign_key "conversation_mutes", "accounts", name: "fk_225b4212bb", on_delete: :cascade
  add_foreign_key "conversation_mutes", "conversations", on_delete: :cascade
  add_foreign_key "custom_filter_keywords", "custom_filters", on_delete: :cascade
  add_foreign_key "custom_filter_statuses", "custom_filters", on_delete: :cascade
  add_foreign_key "custom_filter_statuses", "statuses", on_delete: :cascade
  add_foreign_key "custom_filters", "accounts", on_delete: :cascade
  add_foreign_key "cycle_days", "accounts", on_delete: :cascade
  add_foreign_key "cycle_logs", "accounts", on_delete: :cascade
  add_foreign_key "cycle_profiles", "accounts", on_delete: :cascade
  add_foreign_key "drafts", "accounts", on_delete: :cascade
  add_foreign_key "email_domain_blocks", "email_domain_blocks", column: "parent_id", on_delete: :cascade
  add_foreign_key "event_invitations", "accounts", column: "invited_by_id", on_delete: :cascade
  add_foreign_key "event_invitations", "accounts", on_delete: :cascade
  add_foreign_key "event_invitations", "events", on_delete: :cascade
  add_foreign_key "event_rsvps", "accounts", on_delete: :cascade
  add_foreign_key "event_rsvps", "events", on_delete: :cascade
  add_foreign_key "event_schedule_lines", "accounts", column: "created_by_account_id", on_delete: :nullify
  add_foreign_key "event_schedule_lines", "events", on_delete: :cascade
  add_foreign_key "event_schedule_lines", "freethedream_projects", on_delete: :cascade
  add_foreign_key "events", "accounts", on_delete: :cascade
  add_foreign_key "events", "events", column: "parent_event_id", on_delete: :cascade
  add_foreign_key "events", "media_attachments", column: "image_id", on_delete: :nullify
  add_foreign_key "events", "statuses", on_delete: :nullify
  add_foreign_key "fasp_backfill_requests", "fasp_providers"
  add_foreign_key "fasp_debug_callbacks", "fasp_providers"
  add_foreign_key "fasp_follow_recommendations", "accounts", column: "recommended_account_id"
  add_foreign_key "fasp_follow_recommendations", "accounts", column: "requesting_account_id"
  add_foreign_key "fasp_subscriptions", "fasp_providers"
  add_foreign_key "favourites", "accounts", name: "fk_5eb6c2b873", on_delete: :cascade
  add_foreign_key "favourites", "statuses", name: "fk_b0e856845e", on_delete: :cascade
  add_foreign_key "featured_tags", "accounts", on_delete: :cascade
  add_foreign_key "featured_tags", "tags", on_delete: :cascade
  add_foreign_key "films", "accounts", column: "owner_id", on_delete: :cascade
  add_foreign_key "films", "media_attachments", column: "video_media_attachment_id", on_delete: :nullify
  add_foreign_key "films", "statuses", on_delete: :nullify
  add_foreign_key "follow_recommendation_mutes", "accounts", column: "target_account_id", on_delete: :cascade
  add_foreign_key "follow_recommendation_mutes", "accounts", on_delete: :cascade
  add_foreign_key "follow_recommendation_suppressions", "accounts", on_delete: :cascade
  add_foreign_key "follow_requests", "accounts", column: "target_account_id", name: "fk_9291ec025d", on_delete: :cascade
  add_foreign_key "follow_requests", "accounts", name: "fk_76d644b0e7", on_delete: :cascade
  add_foreign_key "follows", "accounts", column: "target_account_id", name: "fk_745ca29eac", on_delete: :cascade
  add_foreign_key "follows", "accounts", name: "fk_32ed1b5560", on_delete: :cascade
  add_foreign_key "freethedream_activities", "accounts", on_delete: :nullify
  add_foreign_key "freethedream_activities", "freethedream_projects", column: "project_id", on_delete: :cascade
  add_foreign_key "freethedream_activities", "freethedream_projects", column: "root_id", on_delete: :cascade
  add_foreign_key "freethedream_assignments", "accounts", on_delete: :cascade
  add_foreign_key "freethedream_assignments", "freethedream_projects", column: "project_id", on_delete: :cascade
  add_foreign_key "freethedream_claims", "accounts", on_delete: :cascade
  add_foreign_key "freethedream_claims", "freethedream_items", column: "item_id", on_delete: :cascade
  add_foreign_key "freethedream_comments", "accounts", on_delete: :cascade
  add_foreign_key "freethedream_comments", "freethedream_items", column: "quoted_item_id", on_delete: :nullify
  add_foreign_key "freethedream_dependencies", "freethedream_projects", column: "depends_on_id", on_delete: :cascade
  add_foreign_key "freethedream_dependencies", "freethedream_projects", column: "project_id", on_delete: :cascade
  add_foreign_key "freethedream_gang_members", "accounts", on_delete: :cascade
  add_foreign_key "freethedream_gang_members", "freethedream_projects", column: "project_id", on_delete: :cascade
  add_foreign_key "freethedream_items", "accounts", column: "owner_id", on_delete: :nullify
  add_foreign_key "freethedream_items", "freethedream_items", column: "need_id", on_delete: :nullify
  add_foreign_key "freethedream_items", "freethedream_items", column: "source_idea_id", on_delete: :nullify
  add_foreign_key "freethedream_items", "freethedream_mycelium_items", column: "mycelium_item_id", on_delete: :nullify
  add_foreign_key "freethedream_items", "freethedream_projects", column: "root_id", on_delete: :cascade
  add_foreign_key "freethedream_items", "questions", on_delete: :nullify
  add_foreign_key "freethedream_memberships", "accounts", on_delete: :cascade
  add_foreign_key "freethedream_memberships", "freethedream_projects", column: "project_id", on_delete: :cascade
  add_foreign_key "freethedream_mycelium_items", "accounts", on_delete: :cascade
  add_foreign_key "freethedream_placements", "freethedream_items", column: "item_id", on_delete: :cascade
  add_foreign_key "freethedream_placements", "freethedream_projects", column: "project_id", on_delete: :cascade
  add_foreign_key "freethedream_projects", "accounts", column: "owner_id", on_delete: :nullify
  add_foreign_key "freethedream_projects", "freethedream_items", column: "source_idea_id", on_delete: :nullify
  add_foreign_key "freethedream_projects", "freethedream_projects", column: "parent_id", on_delete: :cascade
  add_foreign_key "freethedream_projects", "freethedream_projects", column: "root_id", on_delete: :cascade
  add_foreign_key "freethedream_projects", "krews", on_delete: :nullify
  add_foreign_key "freethedream_projects", "media_attachments", column: "cover_media_attachment_id", on_delete: :nullify
  add_foreign_key "freethedream_reads", "accounts", on_delete: :cascade
  add_foreign_key "freethedream_reads", "freethedream_projects", column: "project_id", on_delete: :cascade
  add_foreign_key "freethedream_suggestions", "accounts", column: "suggested_by_id", on_delete: :nullify
  add_foreign_key "freethedream_suggestions", "accounts", on_delete: :cascade
  add_foreign_key "freethedream_suggestions", "freethedream_items", column: "item_id", on_delete: :cascade
  add_foreign_key "generated_annual_reports", "accounts"
  add_foreign_key "huddle_follows", "accounts", on_delete: :cascade
  add_foreign_key "huddle_follows", "huddle_sessions", on_delete: :cascade
  add_foreign_key "huddle_participants", "accounts", on_delete: :cascade
  add_foreign_key "huddle_participants", "huddle_sessions", on_delete: :cascade
  add_foreign_key "huddle_sessions", "accounts", column: "host_account_id", on_delete: :nullify, validate: false
  add_foreign_key "huddle_sessions", "freethedream_projects", on_delete: :nullify
  add_foreign_key "huddle_sessions", "krews", on_delete: :nullify
  add_foreign_key "identities", "users", name: "fk_bea040f377", on_delete: :cascade
  add_foreign_key "in_person_bumps", "accounts", column: "card_account_id", on_delete: :cascade
  add_foreign_key "in_person_bumps", "accounts", column: "reader_account_id", on_delete: :cascade
  add_foreign_key "instance_moderation_notes", "accounts", on_delete: :cascade
  add_foreign_key "invites", "users", on_delete: :cascade
  add_foreign_key "kar_photos", "kars", on_delete: :cascade
  add_foreign_key "kar_photos", "media_attachments", on_delete: :nullify
  add_foreign_key "kars", "accounts", column: "owner_id", on_delete: :cascade
  add_foreign_key "kars", "media_attachments", column: "cover_media_attachment_id", on_delete: :nullify
  add_foreign_key "kars", "statuses", on_delete: :nullify
  add_foreign_key "kollection_app_screenshots", "kollection_apps", on_delete: :cascade
  add_foreign_key "kollection_app_screenshots", "media_attachments", on_delete: :cascade
  add_foreign_key "kollection_apps", "accounts", column: "keeper_id", on_delete: :nullify
  add_foreign_key "kollection_apps", "media_attachments", column: "cover_media_attachment_id", on_delete: :nullify
  add_foreign_key "kollection_apps", "media_attachments", column: "icon_media_attachment_id", on_delete: :nullify
  add_foreign_key "kollection_apps", "oauth_applications", on_delete: :cascade
  add_foreign_key "korner_attachments", "accounts", column: "created_by_account_id", on_delete: :cascade
  add_foreign_key "korner_content_views", "accounts", on_delete: :cascade
  add_foreign_key "korner_launches", "statuses", on_delete: :nullify
  add_foreign_key "korner_seen_markers", "accounts", on_delete: :cascade
  add_foreign_key "korner_tune_outs", "accounts", on_delete: :cascade
  add_foreign_key "krew_join_requests", "accounts", on_delete: :cascade
  add_foreign_key "krew_join_requests", "krews", on_delete: :cascade
  add_foreign_key "krew_korners", "krews", on_delete: :cascade
  add_foreign_key "krew_memberships", "accounts", on_delete: :cascade
  add_foreign_key "krew_memberships", "events", column: "rsvp_event_id", on_delete: :nullify
  add_foreign_key "krew_memberships", "krews", on_delete: :cascade
  add_foreign_key "krew_requirements", "events", on_delete: :cascade
  add_foreign_key "krew_requirements", "krews", on_delete: :cascade
  add_foreign_key "krews", "accounts", column: "seeded_by_account_id", on_delete: :nullify
  add_foreign_key "library_reflection_photos", "library_reflections", on_delete: :cascade
  add_foreign_key "library_reflection_photos", "media_attachments", on_delete: :nullify
  add_foreign_key "library_reflections", "accounts", on_delete: :cascade
  add_foreign_key "library_reflections", "library_books", on_delete: :cascade
  add_foreign_key "library_reflections", "statuses", on_delete: :nullify
  add_foreign_key "list_accounts", "accounts", on_delete: :cascade
  add_foreign_key "list_accounts", "follow_requests", on_delete: :cascade
  add_foreign_key "list_accounts", "follows", on_delete: :cascade
  add_foreign_key "list_accounts", "lists", on_delete: :cascade
  add_foreign_key "listing_offers", "accounts", column: "offerer_id", on_delete: :cascade
  add_foreign_key "listing_offers", "listings", on_delete: :cascade
  add_foreign_key "listing_lesson_media", "listings", on_delete: :cascade
  add_foreign_key "listing_lesson_media", "media_attachments", on_delete: :cascade
  add_foreign_key "listing_photos", "listings", on_delete: :cascade
  add_foreign_key "listing_photos", "media_attachments", on_delete: :cascade
  add_foreign_key "listing_shop_sections", "listing_shops", on_delete: :cascade
  add_foreign_key "listing_shops", "accounts", on_delete: :cascade
  add_foreign_key "listing_shops", "media_attachments", on_delete: :nullify
  add_foreign_key "listing_ticket_dates", "listings", on_delete: :cascade
  add_foreign_key "listings", "accounts", on_delete: :cascade
  add_foreign_key "lists", "accounts", on_delete: :cascade
  add_foreign_key "live_shares", "accounts", on_delete: :cascade
  add_foreign_key "live_shares", "anthemos_links", on_delete: :cascade
  add_foreign_key "login_activities", "users", on_delete: :cascade
  add_foreign_key "map_country_names", "accounts", column: "removed_by_account_id", on_delete: :nullify
  add_foreign_key "map_country_names", "accounts", on_delete: :nullify
  add_foreign_key "map_place_kustodians", "accounts", column: "invited_by_account_id", on_delete: :nullify
  add_foreign_key "map_place_kustodians", "accounts", on_delete: :cascade
  add_foreign_key "map_place_kustodians", "map_places", on_delete: :cascade
  add_foreign_key "map_places", "accounts", on_delete: :nullify
  add_foreign_key "markers", "users", on_delete: :cascade
  add_foreign_key "mate_tune_outs", "accounts", column: "target_account_id", on_delete: :cascade
  add_foreign_key "mate_tune_outs", "accounts", on_delete: :cascade
  add_foreign_key "media_attachments", "accounts", name: "fk_96dd81e81b", on_delete: :nullify
  add_foreign_key "media_attachments", "scheduled_statuses", on_delete: :nullify
  add_foreign_key "media_attachments", "statuses", on_delete: :nullify
  add_foreign_key "media_tags", "accounts", column: "created_by_account_id", on_delete: :cascade, validate: false
  add_foreign_key "media_tags", "accounts", on_delete: :cascade, validate: false
  add_foreign_key "media_tags", "media_attachments", on_delete: :cascade, validate: false
  add_foreign_key "mentions", "accounts", name: "fk_970d43f9d1", on_delete: :cascade
  add_foreign_key "mentions", "statuses", on_delete: :cascade
  add_foreign_key "moment_froths", "accounts", on_delete: :cascade, validate: false
  add_foreign_key "moment_froths", "moments"
  add_foreign_key "moment_views", "accounts", on_delete: :cascade
  add_foreign_key "moment_views", "moments", on_delete: :cascade
  add_foreign_key "moments", "accounts"
  add_foreign_key "moments", "krews"
  add_foreign_key "moments", "media_attachments"
  add_foreign_key "mutes", "accounts", column: "target_account_id", name: "fk_eecff219ea", on_delete: :cascade
  add_foreign_key "mutes", "accounts", name: "fk_b8d8daf315", on_delete: :cascade
  add_foreign_key "notification_permissions", "accounts", column: "from_account_id", on_delete: :cascade
  add_foreign_key "notification_permissions", "accounts", on_delete: :cascade
  add_foreign_key "notification_policies", "accounts", on_delete: :cascade
  add_foreign_key "notification_requests", "accounts", column: "from_account_id", on_delete: :cascade
  add_foreign_key "notification_requests", "accounts", on_delete: :cascade
  add_foreign_key "notification_requests", "statuses", column: "last_status_id", on_delete: :nullify
  add_foreign_key "notifications", "accounts", column: "from_account_id", name: "fk_fbd6b0bf9e", on_delete: :cascade
  add_foreign_key "notifications", "accounts", name: "fk_c141c8ee55", on_delete: :cascade
  add_foreign_key "nudge_messages", "media_attachments", column: "voice_attachment_id", on_delete: :nullify, validate: false
  add_foreign_key "nudge_messages", "notifications", column: "in_reply_to_notification_id", on_delete: :nullify, validate: false
  add_foreign_key "nudge_messages", "notifications", on_delete: :cascade, validate: false
  add_foreign_key "nudge_reactions", "accounts", on_delete: :cascade
  add_foreign_key "nudge_reactions", "notifications", on_delete: :cascade
  add_foreign_key "nudges_conversation_memberships", "accounts", on_delete: :cascade
  add_foreign_key "nudges_conversation_memberships", "nudges_conversations", column: "conversation_id", on_delete: :cascade
  add_foreign_key "nudges_conversation_messages", "accounts", column: "author_account_id", on_delete: :cascade
  add_foreign_key "nudges_conversation_messages", "nudges_conversations", column: "conversation_id", on_delete: :cascade
  add_foreign_key "nudges_conversations", "accounts", column: "account_a_id", on_delete: :cascade
  add_foreign_key "nudges_conversations", "accounts", column: "account_b_id", on_delete: :cascade
  add_foreign_key "nudges_conversations", "freethedream_projects", on_delete: :cascade
  add_foreign_key "nudges_conversations", "krews", on_delete: :cascade
  add_foreign_key "nudges_events", "accounts", column: "actor_account_id", on_delete: :cascade
  add_foreign_key "nudges_events", "accounts", column: "recipient_account_id", on_delete: :cascade
  add_foreign_key "nudges_events", "nudges_conversations", column: "conversation_id", on_delete: :cascade
  add_foreign_key "nudges_relationships", "accounts", column: "account_a_id", on_delete: :cascade
  add_foreign_key "nudges_relationships", "accounts", column: "account_b_id", on_delete: :cascade
  add_foreign_key "oauth_access_grants", "oauth_applications", column: "application_id", name: "fk_34d54b0a33", on_delete: :cascade
  add_foreign_key "oauth_access_grants", "users", column: "resource_owner_id", name: "fk_63b044929b", on_delete: :cascade
  add_foreign_key "oauth_access_tokens", "oauth_applications", column: "application_id", name: "fk_f5fc4c1ee3", on_delete: :cascade
  add_foreign_key "oauth_access_tokens", "users", column: "resource_owner_id", name: "fk_e84df68546", on_delete: :cascade
  add_foreign_key "oauth_applications", "users", column: "owner_id", name: "fk_b0988c7c0a", on_delete: :cascade
  add_foreign_key "oauth_openid_requests", "oauth_access_grants", column: "access_grant_id", on_delete: :cascade
  add_foreign_key "phase_shares", "accounts", column: "sharer_id", on_delete: :cascade
  add_foreign_key "phase_shares", "accounts", column: "viewer_id", on_delete: :cascade
  add_foreign_key "poll_votes", "accounts", on_delete: :cascade
  add_foreign_key "poll_votes", "polls", on_delete: :cascade
  add_foreign_key "polls", "accounts", on_delete: :cascade
  add_foreign_key "polls", "statuses", on_delete: :cascade
  add_foreign_key "presence_states", "accounts", on_delete: :cascade
  add_foreign_key "preview_card_trends", "preview_cards", on_delete: :cascade
  add_foreign_key "preview_cards", "accounts", column: "author_account_id", on_delete: :nullify
  add_foreign_key "profile_cards", "accounts", on_delete: :cascade
  add_foreign_key "profile_sections", "accounts", on_delete: :cascade
  add_foreign_key "proposal_attachments", "accounts", on_delete: :cascade, validate: false
  add_foreign_key "proposal_attachments", "proposals", on_delete: :cascade, validate: false
  add_foreign_key "proposal_backings", "accounts", on_delete: :cascade, validate: false
  add_foreign_key "proposal_backings", "proposals", on_delete: :cascade, validate: false
  add_foreign_key "proposal_comments", "accounts", on_delete: :cascade, validate: false
  add_foreign_key "proposal_comments", "proposal_comments", column: "parent_id", on_delete: :nullify, validate: false
  add_foreign_key "proposal_comments", "proposals", on_delete: :cascade, validate: false
  add_foreign_key "proposal_joins", "accounts", on_delete: :cascade
  add_foreign_key "proposal_joins", "proposals", on_delete: :cascade
  add_foreign_key "proposal_pull_requests", "proposals", on_delete: :cascade
  add_foreign_key "proposal_votes", "accounts", on_delete: :cascade, validate: false
  add_foreign_key "proposal_votes", "proposals", on_delete: :cascade, validate: false
  add_foreign_key "proposals", "accounts", column: "created_by_account_id", on_delete: :cascade, validate: false
  add_foreign_key "proposals", "proposals", column: "parent_proposal_id", on_delete: :nullify, validate: false
  add_foreign_key "question_seen_markers", "accounts", on_delete: :cascade
  add_foreign_key "question_seen_markers", "questions", on_delete: :cascade
  add_foreign_key "question_skips", "accounts", on_delete: :cascade
  add_foreign_key "question_skips", "questions", on_delete: :cascade
  add_foreign_key "questions", "accounts", column: "created_by_account_id", on_delete: :cascade
  add_foreign_key "questions", "freethedream_projects", on_delete: :cascade
  add_foreign_key "questions", "krews", on_delete: :cascade
  add_foreign_key "quotes", "accounts", column: "quoted_account_id", on_delete: :nullify
  add_foreign_key "quotes", "accounts", on_delete: :cascade
  add_foreign_key "quotes", "statuses", column: "quoted_status_id", on_delete: :nullify
  add_foreign_key "quotes", "statuses", on_delete: :cascade
  add_foreign_key "record_krews", "krews", on_delete: :cascade
  add_foreign_key "record_people", "accounts", on_delete: :cascade
  add_foreign_key "report_notes", "accounts", on_delete: :cascade
  add_foreign_key "report_notes", "reports", on_delete: :cascade
  add_foreign_key "reports", "accounts", column: "action_taken_by_account_id", name: "fk_bca45b75fd", on_delete: :nullify
  add_foreign_key "reports", "accounts", column: "assigned_account_id", on_delete: :nullify
  add_foreign_key "reports", "accounts", column: "target_account_id", name: "fk_eb37af34f0", on_delete: :cascade
  add_foreign_key "reports", "accounts", name: "fk_4b81f7522c", on_delete: :cascade
  add_foreign_key "reports", "oauth_applications", column: "application_id", on_delete: :nullify
  add_foreign_key "roses", "accounts", column: "from_account_id", on_delete: :cascade
  add_foreign_key "roses", "accounts", column: "to_account_id", on_delete: :cascade
  add_foreign_key "rule_translations", "rules", on_delete: :cascade
  add_foreign_key "scheduled_statuses", "accounts", on_delete: :cascade
  add_foreign_key "session_activations", "oauth_access_tokens", column: "access_token_id", name: "fk_957e5bda89", on_delete: :cascade
  add_foreign_key "session_activations", "users", name: "fk_e5fda67334", on_delete: :cascade
  add_foreign_key "severed_relationships", "accounts", column: "local_account_id", on_delete: :cascade
  add_foreign_key "severed_relationships", "accounts", column: "remote_account_id", on_delete: :cascade
  add_foreign_key "severed_relationships", "relationship_severance_events", on_delete: :cascade
  add_foreign_key "status_audience_exclusions", "accounts", on_delete: :cascade
  add_foreign_key "status_audience_exclusions", "statuses", on_delete: :cascade
  add_foreign_key "status_audience_grants", "accounts", on_delete: :cascade
  add_foreign_key "status_audience_grants", "statuses", on_delete: :cascade
  add_foreign_key "status_edits", "accounts", on_delete: :nullify
  add_foreign_key "status_edits", "statuses", on_delete: :cascade
  add_foreign_key "status_pins", "accounts", name: "fk_d4cb435b62", on_delete: :cascade
  add_foreign_key "status_pins", "statuses", on_delete: :cascade
  add_foreign_key "status_stats", "statuses", on_delete: :cascade
  add_foreign_key "status_trends", "accounts", on_delete: :cascade
  add_foreign_key "status_trends", "statuses", on_delete: :cascade
  add_foreign_key "statuses", "accounts", column: "in_reply_to_account_id", name: "fk_c7fa917661", on_delete: :nullify
  add_foreign_key "statuses", "accounts", name: "fk_9bda1543f7", on_delete: :cascade
  add_foreign_key "statuses", "statuses", column: "in_reply_to_id", on_delete: :nullify
  add_foreign_key "statuses", "statuses", column: "reblog_of_id", on_delete: :cascade
  add_foreign_key "statuses_krews", "krews", on_delete: :cascade
  add_foreign_key "statuses_krews", "statuses", on_delete: :cascade
  add_foreign_key "statuses_tags", "statuses", on_delete: :cascade
  add_foreign_key "statuses_tags", "tags", name: "fk_3081861e21", on_delete: :cascade
  add_foreign_key "tag_follows", "accounts", on_delete: :cascade
  add_foreign_key "tag_follows", "tags", on_delete: :cascade
  add_foreign_key "tag_trends", "tags", on_delete: :cascade
  add_foreign_key "tasks", "accounts", column: "assigned_to_account_id", on_delete: :nullify, validate: false
  add_foreign_key "tasks", "proposals", on_delete: :cascade, validate: false
  add_foreign_key "token_accruals", "accounts", on_delete: :cascade
  add_foreign_key "token_balances", "accounts", on_delete: :cascade, validate: false
  add_foreign_key "token_transactions", "accounts", on_delete: :cascade, validate: false
  add_foreign_key "token_transactions", "proposals", on_delete: :nullify, validate: false
  add_foreign_key "tombstones", "accounts", on_delete: :cascade
  add_foreign_key "treks", "accounts", on_delete: :cascade
  add_foreign_key "user_hub_orders", "accounts", on_delete: :cascade
  add_foreign_key "user_invite_requests", "users", on_delete: :cascade
  add_foreign_key "user_korner_settings", "users", on_delete: :cascade
  add_foreign_key "users", "accounts", name: "fk_50500f500d", on_delete: :cascade
  add_foreign_key "users", "invites", on_delete: :nullify
  add_foreign_key "users", "oauth_applications", column: "created_by_application_id", on_delete: :nullify
  add_foreign_key "users", "user_roles", column: "role_id", on_delete: :nullify
  add_foreign_key "wachuneed_brand_backings", "accounts", on_delete: :cascade
  add_foreign_key "wachuneed_brand_backings", "wachuneed_brands", on_delete: :cascade
  add_foreign_key "wachuneed_brands", "accounts", on_delete: :cascade
  add_foreign_key "wachuneed_brands", "media_attachments", on_delete: :nullify
  add_foreign_key "web_push_subscriptions", "oauth_access_tokens", column: "access_token_id", on_delete: :cascade
  add_foreign_key "web_push_subscriptions", "users", on_delete: :cascade
  add_foreign_key "web_settings", "users", name: "fk_11910667b2", on_delete: :cascade
  add_foreign_key "webauthn_credentials", "users", on_delete: :cascade

  create_view "account_summaries", materialized: true, sql_definition: <<-SQL
      SELECT accounts.id AS account_id,
      mode() WITHIN GROUP (ORDER BY t0.language) AS language,
      mode() WITHIN GROUP (ORDER BY t0.sensitive) AS sensitive
     FROM (accounts
       CROSS JOIN LATERAL ( SELECT statuses.account_id,
              statuses.language,
              statuses.sensitive
             FROM statuses
            WHERE ((statuses.account_id = accounts.id) AND (statuses.deleted_at IS NULL) AND (statuses.reblog_of_id IS NULL))
            ORDER BY statuses.id DESC
           LIMIT 20) t0)
    WHERE ((accounts.suspended_at IS NULL) AND (accounts.silenced_at IS NULL) AND (accounts.moved_to_account_id IS NULL) AND (accounts.discoverable = true) AND (accounts.locked = false))
    GROUP BY accounts.id;
  SQL
  add_index "account_summaries", ["account_id", "language", "sensitive"], name: "idx_on_account_id_language_sensitive_250461e1eb"
  add_index "account_summaries", ["account_id"], name: "index_account_summaries_on_account_id", unique: true

  create_view "global_follow_recommendations", materialized: true, sql_definition: <<-SQL
      SELECT account_id,
      sum(rank) AS rank,
      array_agg(reason) AS reason
     FROM ( SELECT account_summaries.account_id,
              ((count(follows.id))::numeric / (1.0 + (count(follows.id))::numeric)) AS rank,
              'most_followed'::text AS reason
             FROM ((follows
               JOIN account_summaries ON ((account_summaries.account_id = follows.target_account_id)))
               JOIN users ON ((users.account_id = follows.account_id)))
            WHERE ((users.current_sign_in_at >= (now() - 'P30D'::interval)) AND (account_summaries.sensitive = false) AND (NOT (EXISTS ( SELECT 1
                     FROM follow_recommendation_suppressions
                    WHERE (follow_recommendation_suppressions.account_id = follows.target_account_id)))))
            GROUP BY account_summaries.account_id
           HAVING (count(follows.id) >= 5)
          UNION ALL
           SELECT account_summaries.account_id,
              (sum((status_stats.reblogs_count + status_stats.favourites_count)) / (1.0 + sum((status_stats.reblogs_count + status_stats.favourites_count)))) AS rank,
              'most_interactions'::text AS reason
             FROM ((status_stats
               JOIN statuses ON ((statuses.id = status_stats.status_id)))
               JOIN account_summaries ON ((account_summaries.account_id = statuses.account_id)))
            WHERE ((statuses.id >= (((date_part('epoch'::text, (now() - 'P30D'::interval)) * (1000)::double precision))::bigint << 16)) AND (account_summaries.sensitive = false) AND (NOT (EXISTS ( SELECT 1
                     FROM follow_recommendation_suppressions
                    WHERE (follow_recommendation_suppressions.account_id = statuses.account_id)))))
            GROUP BY account_summaries.account_id
           HAVING (sum((status_stats.reblogs_count + status_stats.favourites_count)) >= (5)::numeric)) t0
    GROUP BY account_id
    ORDER BY (sum(rank)) DESC;
  SQL
  add_index "global_follow_recommendations", ["account_id"], name: "index_global_follow_recommendations_on_account_id", unique: true

  create_view "instances", materialized: true, sql_definition: <<-SQL
      WITH domain_counts(domain, accounts_count) AS (
           SELECT accounts.domain,
              count(*) AS accounts_count
             FROM accounts
            WHERE (accounts.domain IS NOT NULL)
            GROUP BY accounts.domain
          )
   SELECT domain_counts.domain,
      domain_counts.accounts_count
     FROM domain_counts
  UNION
   SELECT domain_blocks.domain,
      COALESCE(domain_counts.accounts_count, (0)::bigint) AS accounts_count
     FROM (domain_blocks
       LEFT JOIN domain_counts ON (((domain_counts.domain)::text = (domain_blocks.domain)::text)))
  UNION
   SELECT domain_allows.domain,
      COALESCE(domain_counts.accounts_count, (0)::bigint) AS accounts_count
     FROM (domain_allows
       LEFT JOIN domain_counts ON (((domain_counts.domain)::text = (domain_allows.domain)::text)));
  SQL
  add_index "instances", "reverse(('.'::text || (domain)::text)), domain", name: "index_instances_on_reverse_domain"
  add_index "instances", ["domain"], name: "index_instances_on_domain", unique: true

  create_view "user_ips", sql_definition: <<-SQL
      SELECT user_id,
      ip,
      max(used_at) AS used_at
     FROM ( SELECT users.id AS user_id,
              users.sign_up_ip AS ip,
              users.created_at AS used_at
             FROM users
            WHERE (users.sign_up_ip IS NOT NULL)
          UNION ALL
           SELECT session_activations.user_id,
              session_activations.ip,
              session_activations.updated_at
             FROM session_activations
          UNION ALL
           SELECT login_activities.user_id,
              login_activities.ip,
              login_activities.created_at
             FROM login_activities
            WHERE (login_activities.success = true)) t0
    GROUP BY user_id, ip;
  SQL
end
