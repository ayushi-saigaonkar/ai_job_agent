class CreateApplications < ActiveRecord::Migration[8.1]
  def change
    create_table :applications do |t|
      t.references :job, index: { unique: true }, null: false, foreign_key: true
      t.references :candidate_profile, null: false, foreign_key: true
      t.integer  :status,                null: false, default: 0
      t.datetime :applied_at
      t.datetime :last_status_change_at, null: false
      t.text     :notes

      t.timestamps
    end

    add_index :applications, :status
  end
end
