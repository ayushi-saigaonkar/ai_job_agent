require "test_helper"

class ApplicationsFlowTest < ActionDispatch::IntegrationTest
  setup { Application.delete_all }

  test "GET /applications renders one card per status column" do
    Application.create!(job: jobs(:rails_remote),  candidate_profile: candidate_profiles(:ayushi), status: "applied")
    Application.create!(job: jobs(:devops_onsite), candidate_profile: candidate_profiles(:ayushi), status: "saved")

    get applications_path
    assert_response :success
    assert_select ".kanban-col", 6
    assert_select ".kanban-card", 2
  end

  test "POST /jobs/:id/application creates a Saved application via Turbo Stream" do
    job = jobs(:rails_remote)

    assert_difference -> { Application.count }, 1 do
      post job_application_path(job), params: { status: "saved" },
           headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end

    assert_response :success
    assert_match(/turbo-stream action="replace"/, response.body)
    assert_match(dom_id(job, :app_panel), response.body)
    assert_equal "saved", job.reload.application.status
  end

  test "POST with status=applied stamps applied_at" do
    job = jobs(:rails_remote)
    post job_application_path(job), params: { status: "applied" }
    assert_not_nil job.reload.application.applied_at
  end

  test "PATCH /jobs/:id/application updates status from Saved to Interview" do
    job = jobs(:rails_remote)
    Application.create!(job: job, candidate_profile: candidate_profiles(:ayushi), status: "saved")

    patch job_application_path(job),
          params:  { application: { status: "interview" } },
          headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :success
    assert_equal "interview", job.reload.application.status
  end

  test "Kanban PATCH redirects back to /applications when return_to is set" do
    job = jobs(:rails_remote)
    Application.create!(job: job, candidate_profile: candidate_profiles(:ayushi), status: "saved")

    patch job_application_path(job),
          params: { application: { status: "applied" }, return_to: applications_path }

    assert_redirected_to applications_path
  end

  test "dashboard renders application count" do
    Application.create!(job: jobs(:rails_remote), candidate_profile: candidate_profiles(:ayushi), status: "applied")
    get root_path
    assert_response :success
    assert_match "Applications", response.body
    assert_match(/1\s*applied/, response.body)
  end
end
