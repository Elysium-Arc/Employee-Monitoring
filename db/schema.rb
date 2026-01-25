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

ActiveRecord::Schema[8.1].define(version: 2026_01_25_000002) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "activity_logs", force: :cascade do |t|
    t.integer "activity_type", null: false
    t.datetime "created_at", null: false
    t.jsonb "metadata", default: {}
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.bigint "work_session_id"
    t.index ["activity_type"], name: "index_activity_logs_on_activity_type"
    t.index ["created_at"], name: "index_activity_logs_on_created_at"
    t.index ["user_id", "created_at"], name: "index_activity_logs_on_user_id_and_created_at"
    t.index ["user_id"], name: "index_activity_logs_on_user_id"
    t.index ["work_session_id", "activity_type"], name: "index_activity_logs_on_work_session_id_and_activity_type"
    t.index ["work_session_id"], name: "index_activity_logs_on_work_session_id"
  end

  create_table "agent_tokens", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "device_name"
    t.datetime "last_used_at"
    t.datetime "revoked_at"
    t.string "token_digest", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["token_digest"], name: "index_agent_tokens_on_token_digest", unique: true
    t.index ["user_id", "revoked_at"], name: "index_agent_tokens_on_user_id_and_revoked_at"
    t.index ["user_id"], name: "index_agent_tokens_on_user_id"
  end

  create_table "departments", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.time "expected_shift_start", default: "2000-01-01 09:00:00"
    t.bigint "manager_id"
    t.string "name", null: false
    t.integer "projects_count", default: 0, null: false
    t.integer "shift_grace_period_minutes", default: 30
    t.datetime "updated_at", null: false
    t.integer "users_count", default: 0, null: false
    t.index ["manager_id"], name: "index_departments_on_manager_id"
    t.index ["name"], name: "index_departments_on_name", unique: true
  end

  create_table "notification_preferences", force: :cascade do |t|
    t.integer "break_threshold_minutes", default: 60
    t.datetime "created_at", null: false
    t.boolean "email_adjustment_requested", default: true
    t.boolean "email_adjustment_resolved", default: true
    t.boolean "email_extended_break", default: false
    t.boolean "email_long_idle", default: false
    t.boolean "email_missed_shift", default: true
    t.boolean "email_session_auto_ended", default: true
    t.integer "idle_threshold_minutes", default: 30
    t.boolean "in_app_adjustment_requested", default: true
    t.boolean "in_app_adjustment_resolved", default: true
    t.boolean "in_app_extended_break", default: true
    t.boolean "in_app_long_idle", default: true
    t.boolean "in_app_missed_shift", default: true
    t.boolean "in_app_session_auto_ended", default: true
    t.time "quiet_hours_end"
    t.time "quiet_hours_start"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["user_id"], name: "index_notification_preferences_on_user_id", unique: true
  end

  create_table "notifications", force: :cascade do |t|
    t.bigint "actor_id"
    t.datetime "created_at", null: false
    t.datetime "emailed_at"
    t.text "message"
    t.jsonb "metadata", default: {}
    t.bigint "notifiable_id"
    t.string "notifiable_type"
    t.integer "notification_type", null: false
    t.datetime "read_at"
    t.bigint "recipient_id", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["actor_id"], name: "index_notifications_on_actor_id"
    t.index ["created_at"], name: "index_notifications_on_created_at"
    t.index ["notifiable_type", "notifiable_id"], name: "index_notifications_on_notifiable"
    t.index ["notifiable_type", "notifiable_id"], name: "index_notifications_on_notifiable_type_and_notifiable_id"
    t.index ["recipient_id", "notification_type"], name: "index_notifications_on_recipient_id_and_notification_type"
    t.index ["recipient_id", "read_at"], name: "index_notifications_on_recipient_id_and_read_at"
    t.index ["recipient_id"], name: "index_notifications_on_recipient_id"
  end

  create_table "projects", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.date "deadline"
    t.bigint "department_id"
    t.text "description"
    t.string "name", null: false
    t.integer "status", default: 0, null: false
    t.integer "tasks_count", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["deadline"], name: "index_projects_on_deadline"
    t.index ["department_id", "status"], name: "index_projects_on_department_id_and_status"
    t.index ["department_id"], name: "index_projects_on_department_id"
    t.index ["status"], name: "index_projects_on_status"
  end

  create_table "screenshots", force: :cascade do |t|
    t.integer "activity_level", default: 1, null: false
    t.datetime "captured_at", null: false
    t.datetime "created_at", null: false
    t.string "current_app_name"
    t.string "current_window_title"
    t.integer "keystrokes", default: 0, null: false
    t.integer "mouse_clicks", default: 0, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.bigint "work_session_id", null: false
    t.index ["activity_level"], name: "index_screenshots_on_activity_level"
    t.index ["captured_at"], name: "index_screenshots_on_captured_at"
    t.index ["user_id", "captured_at"], name: "index_screenshots_on_user_id_and_captured_at"
    t.index ["user_id"], name: "index_screenshots_on_user_id"
    t.index ["work_session_id", "captured_at"], name: "index_screenshots_on_work_session_id_and_captured_at"
    t.index ["work_session_id"], name: "index_screenshots_on_work_session_id"
  end

  create_table "task_time_entries", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "duration_seconds", default: 0, null: false
    t.datetime "ended_at"
    t.text "notes"
    t.datetime "started_at", null: false
    t.bigint "task_id"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.bigint "work_session_id"
    t.index ["started_at"], name: "index_task_time_entries_on_started_at"
    t.index ["task_id", "started_at"], name: "index_task_time_entries_on_task_id_and_started_at"
    t.index ["task_id"], name: "index_task_time_entries_on_task_id"
    t.index ["user_id", "started_at"], name: "index_task_time_entries_on_user_id_and_started_at"
    t.index ["user_id", "started_at"], name: "index_time_entries_without_task", where: "(task_id IS NULL)"
    t.index ["user_id"], name: "index_task_time_entries_on_user_id"
    t.index ["work_session_id"], name: "index_task_time_entries_on_work_session_id"
  end

  create_table "tasks", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.date "due_date"
    t.decimal "estimated_hours", precision: 6, scale: 2
    t.integer "priority", default: 1, null: false
    t.bigint "project_id"
    t.integer "status", default: 0, null: false
    t.integer "task_time_entries_count", default: 0, null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.index ["due_date"], name: "index_tasks_on_due_date"
    t.index ["priority"], name: "index_tasks_on_priority"
    t.index ["project_id", "status"], name: "index_tasks_on_project_id_and_status"
    t.index ["project_id"], name: "index_tasks_on_project_id"
    t.index ["status"], name: "index_tasks_on_status"
    t.index ["user_id", "status"], name: "index_tasks_on_user_id_and_status"
    t.index ["user_id"], name: "index_tasks_on_user_id"
  end

  create_table "time_adjustments", force: :cascade do |t|
    t.bigint "adjustable_id"
    t.string "adjustable_type"
    t.integer "adjustment_type", null: false
    t.datetime "created_at", null: false
    t.integer "original_duration_seconds"
    t.datetime "original_ended_at"
    t.datetime "original_started_at"
    t.text "reason", null: false
    t.date "requested_date"
    t.integer "requested_duration_seconds"
    t.datetime "requested_ended_at"
    t.datetime "requested_started_at"
    t.datetime "reviewed_at"
    t.bigint "reviewer_id"
    t.text "reviewer_notes"
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["adjustable_type", "adjustable_id"], name: "index_time_adjustments_on_adjustable"
    t.index ["adjustable_type", "adjustable_id"], name: "index_time_adjustments_on_adjustable_type_and_adjustable_id"
    t.index ["reviewed_at"], name: "index_time_adjustments_on_reviewed_at"
    t.index ["reviewer_id"], name: "index_time_adjustments_on_reviewer_id"
    t.index ["status"], name: "index_time_adjustments_on_status"
    t.index ["user_id", "status"], name: "index_time_adjustments_on_user_id_and_status"
    t.index ["user_id"], name: "index_time_adjustments_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "current_sign_in_at"
    t.string "current_sign_in_ip"
    t.bigint "department_id"
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "first_name"
    t.string "last_name"
    t.datetime "last_sign_in_at"
    t.string "last_sign_in_ip"
    t.string "locale", default: "en"
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.integer "role", default: 0, null: false
    t.integer "sign_in_count", default: 0, null: false
    t.integer "tasks_count", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_users_on_active"
    t.index ["department_id"], name: "index_users_on_department_id"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["role"], name: "index_users_on_role"
  end

  create_table "work_breaks", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "ended_at"
    t.datetime "started_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "work_session_id", null: false
    t.index ["work_session_id", "ended_at"], name: "index_breaks_on_active", where: "(ended_at IS NULL)"
    t.index ["work_session_id", "started_at"], name: "index_work_breaks_on_work_session_id_and_started_at"
    t.index ["work_session_id"], name: "index_work_breaks_on_work_session_id"
  end

  create_table "work_sessions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "ended_at"
    t.text "notes"
    t.integer "screenshots_count", default: 0, null: false
    t.datetime "started_at", null: false
    t.integer "status", default: 0, null: false
    t.integer "total_active_seconds", default: 0, null: false
    t.integer "total_idle_seconds", default: 0, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.integer "work_breaks_count", default: 0, null: false
    t.index ["started_at"], name: "index_work_sessions_on_started_at"
    t.index ["status"], name: "index_work_sessions_on_status"
    t.index ["user_id", "started_at"], name: "index_work_sessions_on_user_id_and_started_at"
    t.index ["user_id", "status"], name: "index_work_sessions_on_user_id_and_status"
    t.index ["user_id"], name: "index_work_sessions_on_user_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "activity_logs", "users"
  add_foreign_key "activity_logs", "work_sessions"
  add_foreign_key "agent_tokens", "users"
  add_foreign_key "departments", "users", column: "manager_id"
  add_foreign_key "notification_preferences", "users"
  add_foreign_key "notifications", "users", column: "actor_id"
  add_foreign_key "notifications", "users", column: "recipient_id"
  add_foreign_key "projects", "departments"
  add_foreign_key "screenshots", "users"
  add_foreign_key "screenshots", "work_sessions"
  add_foreign_key "task_time_entries", "tasks"
  add_foreign_key "task_time_entries", "users"
  add_foreign_key "task_time_entries", "work_sessions"
  add_foreign_key "tasks", "projects"
  add_foreign_key "tasks", "users"
  add_foreign_key "time_adjustments", "users"
  add_foreign_key "time_adjustments", "users", column: "reviewer_id"
  add_foreign_key "users", "departments"
  add_foreign_key "work_breaks", "work_sessions"
  add_foreign_key "work_sessions", "users"
end
