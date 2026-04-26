require "test_helper"

class ApplicationTest < ActiveSupport::TestCase
  test "default status is :saved on new records" do
    app = Application.new
    assert_equal "saved", app.status
  end

  test "one Application per Job" do
    dup = Application.new(
      job:               jobs(:rails_remote),
      candidate_profile: candidate_profiles(:ayushi),
      status:            "saved"
    )
    assert_not dup.valid?
    assert_includes dup.errors[:job_id], "has already been taken"
  end

  test "stamping applied_at when status moves to :applied" do
    app = applications(:saved_devops)
    assert_nil app.applied_at
    app.update!(status: "applied")
    assert_not_nil app.applied_at
  end

  test "applied_at is preserved across subsequent transitions" do
    app = applications(:applied_rails)
    original = app.applied_at
    app.update!(status: "interview")
    assert_equal original.to_i, app.reload.applied_at.to_i
  end

  test "last_status_change_at updates on every status change" do
    app = applications(:applied_rails)
    travel 1.day do
      app.update!(status: "interview")
      assert_in_delta Time.current.to_i, app.reload.last_status_change_at.to_i, 5
    end
  end

  test ".open scope excludes rejected and withdrawn" do
    Application.find_by(job: jobs(:devops_onsite))&.destroy   # clear fixture
    closed = Application.create!(
      job:               jobs(:devops_onsite),
      candidate_profile: candidate_profiles(:ayushi),
      status:            "rejected"
    )
    open_app = applications(:applied_rails)

    assert_includes Application.open, open_app
    assert_not_includes Application.open, closed
  end

  test "status_label returns the human-readable label" do
    assert_equal "Applied", applications(:applied_rails).status_label
    assert_equal "Saved",   applications(:saved_devops).status_label
  end
end
