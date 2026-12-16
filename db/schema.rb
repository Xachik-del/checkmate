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

ActiveRecord::Schema[8.1].define(version: 2026_12_16_160001) do
  create_table "activity_logs", force: :cascade do |t|
    t.integer "actor_id", null: false
    t.integer "checklist_id", null: false
    t.integer "assignment_id"
    t.string "action", null: false
    t.json "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.index ["actor_id"], name: "index_activity_logs_on_actor_id"
    t.index ["assignment_id"], name: "index_activity_logs_on_assignment_id"
    t.index ["checklist_id"], name: "index_activity_logs_on_checklist_id"
    t.index ["created_at"], name: "index_activity_logs_on_created_at"
    t.check_constraint "action IN ('checklist_created', 'checklist_updated', 'checklist_deleted', 'assignment_created', 'assignment_started', 'assignment_completed')", name: "activity_logs_action_valid"
  end

  create_table "answers", force: :cascade do |t|
    t.integer "assignment_question_id", null: false
    t.json "value", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["assignment_question_id"], name: "index_answers_on_assignment_question_id", unique: true
  end

  create_table "assignment_questions", force: :cascade do |t|
    t.integer "assignment_id", null: false
    t.integer "source_question_id"
    t.text "prompt", null: false
    t.string "question_type", null: false
    t.boolean "required", default: false, null: false
    t.json "options", default: [], null: false
    t.integer "position", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["assignment_id", "position"], name: "index_assignment_questions_on_assignment_id_and_position"
    t.index ["source_question_id"], name: "index_assignment_questions_on_source_question_id"
    t.check_constraint "question_type IN ('checkbox', 'radio', 'short_text', 'long_text')", name: "assignment_questions_type_valid"
  end

  create_table "assignments", force: :cascade do |t|
    t.integer "checklist_id", null: false
    t.integer "assignee_id", null: false
    t.integer "assigned_by_id", null: false
    t.string "status", default: "pending", null: false
    t.datetime "due_at"
    t.text "note"
    t.datetime "started_at"
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "checklist_title", null: false
    t.index ["assigned_by_id"], name: "index_assignments_on_assigned_by_id"
    t.index ["assignee_id"], name: "index_assignments_on_assignee_id"
    t.index ["checklist_id", "assignee_id"], name: "index_assignments_on_open_checklist_and_assignee", unique: true, where: "status <> 'completed'"
    t.index ["checklist_id"], name: "index_assignments_on_checklist_id"
    t.check_constraint "(status = 'completed') = (completed_at IS NOT NULL)", name: "assignments_completed_at_matches_status"
    t.check_constraint "(status = 'pending') = (started_at IS NULL)", name: "assignments_started_at_matches_status"
    t.check_constraint "assignee_id <> assigned_by_id", name: "assignments_not_self_assigned"
    t.check_constraint "status IN ('pending', 'in_progress', 'completed')", name: "assignments_status_valid"
  end

  create_table "checklists", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "title", null: false
    t.text "description"
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_checklists_on_user_id"
    t.check_constraint "length(trim(title)) > 0", name: "checklists_title_not_blank"
  end

  create_table "questions", force: :cascade do |t|
    t.integer "checklist_id", null: false
    t.text "prompt", null: false
    t.string "question_type", null: false
    t.boolean "required", default: false, null: false
    t.json "options", default: [], null: false
    t.integer "position", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["checklist_id", "position"], name: "index_questions_on_checklist_id_and_position"
    t.check_constraint "question_type IN ('checkbox', 'radio', 'short_text', 'long_text')", name: "questions_type_valid"
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  add_foreign_key "activity_logs", "assignments"
  add_foreign_key "activity_logs", "checklists"
  add_foreign_key "activity_logs", "users", column: "actor_id"
  add_foreign_key "answers", "assignment_questions"
  add_foreign_key "assignment_questions", "assignments"
  add_foreign_key "assignment_questions", "questions", column: "source_question_id", on_delete: :nullify
  add_foreign_key "assignments", "checklists"
  add_foreign_key "assignments", "users", column: "assigned_by_id"
  add_foreign_key "assignments", "users", column: "assignee_id"
  add_foreign_key "checklists", "users"
  add_foreign_key "questions", "checklists"
  add_foreign_key "sessions", "users"
end
