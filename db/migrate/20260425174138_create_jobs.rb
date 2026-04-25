class CreateJobs < ActiveRecord::Migration[8.1]
  def change
    create_table :jobs do |t|
      t.string   :external_id,      null: false
      t.string   :source,           null: false, default: "seed"
      t.string   :title,            null: false
      t.string   :company,          null: false
      t.string   :location
      t.boolean  :remote,           null: false, default: false
      t.string   :employment_type
      t.string   :seniority
      t.integer  :salary_min
      t.integer  :salary_max
      t.string   :currency,         null: false, default: "USD"
      t.text     :description,      null: false
      t.string   :apply_url
      t.datetime :posted_at
      t.string   :skills,           array: true, default: [], null: false

      t.timestamps
    end

    add_index :jobs, :external_id, unique: true
    add_index :jobs, :skills,    using: :gin
    add_index :jobs, :posted_at
  end
end
