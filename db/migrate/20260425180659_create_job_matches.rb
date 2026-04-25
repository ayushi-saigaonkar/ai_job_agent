class CreateJobMatches < ActiveRecord::Migration[8.1]
  def change
    create_table :job_matches do |t|
      t.references :job, index: { unique: true }, null: false, foreign_key: true
      t.references :candidate_profile, null: false, foreign_key: true
      t.integer  :score
      t.string   :verdict
      t.text     :reasoning
      t.jsonb    :strengths,           default: []
      t.jsonb    :gaps,                default: []
      t.string   :model
      t.integer  :prompt_tokens,       default: 0
      t.integer  :completion_tokens,   default: 0
      t.integer  :cached_input_tokens, default: 0
      t.datetime :scored_at
      t.text     :last_error

      t.timestamps
    end
  end
end
