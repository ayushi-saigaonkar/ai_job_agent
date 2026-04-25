# Idempotent — safe to run repeatedly.
require "yaml"
require "json"

profile_attrs = YAML.load_file(Rails.root.join("db/seeds/candidate_profile.yml"))

profile = CandidateProfile.find_or_initialize_by(email: profile_attrs.fetch("email"))
profile.assign_attributes(profile_attrs)
profile.save!
puts "  Seeded CandidateProfile: #{profile.email}"

raw_jobs = JSON.parse(Rails.root.join("db/seeds/jobs.json").read)
upserted = raw_jobs.map do |attrs|
  attrs.merge(
    "posted_at"  => Time.iso8601(attrs.fetch("posted_at")),
    "created_at" => Time.current,
    "updated_at" => Time.current
  )
end

Job.upsert_all(upserted, unique_by: :external_id)
puts "  Seeded #{Job.count} Jobs (#{Job.distinct.pluck(:source).join(', ')})"
