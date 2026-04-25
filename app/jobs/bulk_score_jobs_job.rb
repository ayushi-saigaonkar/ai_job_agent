class BulkScoreJobsJob < ApplicationJob
  queue_as :ai

  # Fans out one ScoreJobMatchJob per unscored Job. Idempotent re-runs are safe —
  # any Job with an existing JobMatch is skipped here.
  def perform
    Job.unscored.find_each do |job|
      ScoreJobMatchJob.perform_later(job.id)
    end
  end
end
