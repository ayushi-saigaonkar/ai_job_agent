require "test_helper"

class ScoreJobMatchJobTest < ActiveJob::TestCase
  setup do
    JobMatch.delete_all
    ENV["CLAUDE_DISABLED"] = "true"
  end

  teardown { ENV.delete("CLAUDE_DISABLED") }

  test "performs the matcher and persists a JobMatch" do
    job = jobs(:rails_remote)

    assert_difference -> { JobMatch.count }, 1 do
      ScoreJobMatchJob.perform_now(job.id)
    end

    assert_not_nil job.reload.job_match
  end
end

class BulkScoreJobsJobTest < ActiveJob::TestCase
  setup do
    JobMatch.delete_all
    ENV["CLAUDE_DISABLED"] = "true"
  end

  teardown { ENV.delete("CLAUDE_DISABLED") }

  test "enqueues one ScoreJobMatchJob per unscored Job" do
    expected = Job.count
    assert_enqueued_jobs(expected, only: ScoreJobMatchJob) do
      BulkScoreJobsJob.perform_now
    end
  end
end
