require "test_helper"

class JobsBrowsingTest < ActionDispatch::IntegrationTest
  test "dashboard renders profile + recent jobs" do
    get root_path
    assert_response :success
    assert_select "h1", "AI Job Agent"
    assert_select "a", text: jobs(:rails_remote).title
  end

  test "jobs index lists fixtures and supports skill filter" do
    get jobs_path
    assert_response :success
    assert_select "a", text: jobs(:rails_remote).title
    assert_select "a", text: jobs(:devops_onsite).title

    get jobs_path(skill: "PostgreSQL")
    assert_response :success
    assert_select "a", text: jobs(:rails_remote).title
    assert_select "a", text: jobs(:devops_onsite).title, count: 0
  end

  test "jobs index supports remote-only filter" do
    get jobs_path(remote: "true")
    assert_response :success
    assert_select "a", text: jobs(:rails_remote).title
    assert_select "a", text: jobs(:devops_onsite).title, count: 0
  end

  test "job show page renders JD" do
    get job_path(jobs(:rails_remote))
    assert_response :success
    assert_select "h1", jobs(:rails_remote).title
    assert_match jobs(:rails_remote).description, response.body
  end

  test "profile show + edit pages render" do
    get profile_path
    assert_response :success
    assert_select "h1", candidate_profiles(:ayushi).full_name

    get edit_profile_path
    assert_response :success
    assert_select "form"
  end

  test "profile update saves comma-separated skills as array" do
    patch profile_path, params: {
      candidate_profile: {
        full_name: "Updated Name",
        email:     candidate_profiles(:ayushi).email,
        skills_raw: "Ruby, Go, Rust"
      }
    }
    assert_redirected_to profile_path
    assert_equal ["Ruby", "Go", "Rust"], candidate_profiles(:ayushi).reload.skills
    assert_equal "Updated Name",          candidate_profiles(:ayushi).full_name
  end
end
