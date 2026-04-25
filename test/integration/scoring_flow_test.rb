require "test_helper"

class ScoringFlowTest < ActionDispatch::IntegrationTest
  setup do
    JobMatch.delete_all
    ENV["CLAUDE_DISABLED"] = "true"
  end

  teardown { ENV.delete("CLAUDE_DISABLED") }

  test "POST /jobs/:id/job_match scores the job and returns Turbo Streams" do
    job = jobs(:rails_remote)

    assert_difference -> { JobMatch.count }, 1 do
      post job_job_match_path(job), headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end

    assert_response :success
    assert_equal "text/vnd.turbo-stream.html", response.media_type
    assert_match(/turbo-stream action="replace"/, response.body)
    assert_match(dom_id(job, :score_badge), response.body)
    assert_match(dom_id(job, :match_panel), response.body)
  end

  test "GET /jobs/:id renders match panel populated when a match exists" do
    job = jobs(:rails_remote)
    Claude::Matcher.new.call(job: job, profile: candidate_profiles(:ayushi))

    get job_path(job)
    assert_response :success
    assert_select "##{dom_id(job, :match_panel)}"
    assert_match "/100", response.body  # the "X/100" header
  end

  test "GET /jobs renders the unscored badge for a job with no match" do
    job = jobs(:rails_remote)

    get jobs_path
    assert_response :success
    assert_select "##{dom_id(job, :score_badge)}.score-unscored"
  end

  test "POST /jobs/score_all enqueues BulkScoreJobsJob" do
    assert_enqueued_with(job: BulkScoreJobsJob) do
      post score_all_jobs_path
    end
    assert_redirected_to jobs_path
  end

  test "dashboard renders token totals" do
    Claude::Matcher.new.call(job: jobs(:rails_remote), profile: candidate_profiles(:ayushi))
    get root_path
    assert_response :success
    assert_match "Total tokens used", response.body
    assert_match "Cached input tokens", response.body
  end
end
