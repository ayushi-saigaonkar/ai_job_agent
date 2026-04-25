namespace :app do
  desc "Truncate all data tables and reload seeds (demo lifeline)"
  task reseed: :environment do
    # Tables to wipe in FK-safe order. Add new tables here as the schema grows.
    [Job, CandidateProfile].each do |model|
      model.connection.execute("TRUNCATE TABLE #{model.table_name} RESTART IDENTITY CASCADE")
      puts "  Truncated #{model.table_name}"
    end
    Rake::Task["db:seed"].invoke
  end
end
