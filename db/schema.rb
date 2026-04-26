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

ActiveRecord::Schema[8.1].define(version: 2026_04_26_083420) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "applications", force: :cascade do |t|
    t.datetime "applied_at"
    t.bigint "candidate_profile_id", null: false
    t.datetime "created_at", null: false
    t.bigint "job_id", null: false
    t.datetime "last_status_change_at", null: false
    t.text "notes"
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["candidate_profile_id"], name: "index_applications_on_candidate_profile_id"
    t.index ["job_id"], name: "index_applications_on_job_id", unique: true
    t.index ["status"], name: "index_applications_on_status"
  end

  create_table "candidate_profiles", force: :cascade do |t|
    t.text "base_resume"
    t.datetime "created_at", null: false
    t.string "desired_roles", default: [], null: false, array: true
    t.string "email", null: false
    t.string "full_name", null: false
    t.string "headline"
    t.string "location"
    t.string "phone"
    t.string "skills", default: [], null: false, array: true
    t.text "summary"
    t.datetime "updated_at", null: false
    t.integer "years_experience"
    t.index ["email"], name: "index_candidate_profiles_on_email", unique: true
    t.index ["skills"], name: "index_candidate_profiles_on_skills", using: :gin
  end

  create_table "job_matches", force: :cascade do |t|
    t.integer "cached_input_tokens", default: 0
    t.bigint "candidate_profile_id", null: false
    t.integer "completion_tokens", default: 0
    t.datetime "created_at", null: false
    t.jsonb "gaps", default: []
    t.bigint "job_id", null: false
    t.text "last_error"
    t.string "model"
    t.integer "prompt_tokens", default: 0
    t.text "reasoning"
    t.integer "score"
    t.datetime "scored_at"
    t.jsonb "strengths", default: []
    t.datetime "updated_at", null: false
    t.string "verdict"
    t.index ["candidate_profile_id"], name: "index_job_matches_on_candidate_profile_id"
    t.index ["job_id"], name: "index_job_matches_on_job_id", unique: true
  end

  create_table "jobs", force: :cascade do |t|
    t.string "apply_url"
    t.string "company", null: false
    t.datetime "created_at", null: false
    t.string "currency", default: "USD", null: false
    t.text "description", null: false
    t.string "employment_type"
    t.string "external_id", null: false
    t.string "location"
    t.datetime "posted_at"
    t.boolean "remote", default: false, null: false
    t.integer "salary_max"
    t.integer "salary_min"
    t.string "seniority"
    t.string "skills", default: [], null: false, array: true
    t.string "source", default: "seed", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["external_id"], name: "index_jobs_on_external_id", unique: true
    t.index ["posted_at"], name: "index_jobs_on_posted_at"
    t.index ["skills"], name: "index_jobs_on_skills", using: :gin
  end

  add_foreign_key "applications", "candidate_profiles"
  add_foreign_key "applications", "jobs"
  add_foreign_key "job_matches", "candidate_profiles"
  add_foreign_key "job_matches", "jobs"
end
