class CreateCandidateProfiles < ActiveRecord::Migration[8.1]
  def change
    create_table :candidate_profiles do |t|
      t.string  :full_name,        null: false
      t.string  :email,            null: false
      t.string  :phone
      t.string  :location
      t.string  :headline
      t.text    :summary
      t.text    :base_resume
      t.string  :skills,           array: true, default: [], null: false
      t.string  :desired_roles,    array: true, default: [], null: false
      t.integer :years_experience

      t.timestamps
    end

    add_index :candidate_profiles, :email, unique: true
    add_index :candidate_profiles, :skills, using: :gin
  end
end
