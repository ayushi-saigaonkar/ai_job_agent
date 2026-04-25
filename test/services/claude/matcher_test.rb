require "test_helper"

class Claude::MatcherTest < ActiveSupport::TestCase
  setup do
    JobMatch.delete_all  # fixtures pre-populate; this test wants a clean slate
    ENV["CLAUDE_DISABLED"] = "true"
  end

  teardown { ENV.delete("CLAUDE_DISABLED") }

  test "creates a JobMatch from the stubbed Claude response" do
    job     = jobs(:rails_remote)
    profile = candidate_profiles(:ayushi)

    assert_difference -> { JobMatch.count }, 1 do
      Claude::Matcher.new.call(job: job, profile: profile)
    end

    match = job.reload.job_match
    assert_not_nil match
    assert_includes 0..100, match.score
    assert_includes %w[strong fair weak], match.verdict
    assert_equal "stub-model", match.model
    assert match.scored_at.present?
    assert_kind_of Array, match.strengths
    assert_kind_of Array, match.gaps
  end

  test "re-scoring a job overwrites the existing JobMatch (idempotent)" do
    job     = jobs(:rails_remote)
    profile = candidate_profiles(:ayushi)

    Claude::Matcher.new.call(job: job, profile: profile)
    first_id = job.reload.job_match.id

    assert_no_difference -> { JobMatch.count } do
      Claude::Matcher.new.call(job: job, profile: profile)
    end

    assert_equal first_id, job.reload.job_match.id
  end

  test "API failure records last_error and re-raises" do
    job     = jobs(:rails_remote)
    profile = candidate_profiles(:ayushi)

    failing_client = Object.new
    def failing_client.call(**) = raise(RuntimeError, "boom")

    assert_raises(RuntimeError) do
      Claude::Matcher.new(client: failing_client).call(job: job, profile: profile)
    end

    match = job.reload.job_match
    assert_not_nil match
    assert_match(/boom/, match.last_error)
  end
end
