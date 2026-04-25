require "test_helper"

class JobTest < ActiveSupport::TestCase
  test "requires external_id, title, company, description" do
    j = Job.new
    assert_not j.valid?
    %i[external_id title company description].each do |attr|
      assert_includes j.errors[attr], "can't be blank", "missing presence on #{attr}"
    end
  end

  test "external_id is unique" do
    dup = Job.new(jobs(:rails_remote).attributes.except("id"))
    assert_not dup.valid?
    assert_includes dup.errors[:external_id], "has already been taken"
  end

  test "remote_only scope" do
    assert_includes Job.remote_only, jobs(:rails_remote)
    assert_not_includes Job.remote_only, jobs(:devops_onsite)
  end

  test "with_skill scope filters by Postgres array membership" do
    assert_includes Job.with_skill("PostgreSQL"),  jobs(:rails_remote)
    assert_not_includes Job.with_skill("PostgreSQL"), jobs(:devops_onsite)
  end

  test "search scope matches title, company, or description (case-insensitive)" do
    assert_includes Job.search("acme"),       jobs(:rails_remote)
    assert_includes Job.search("kubernetes"), jobs(:devops_onsite)
    assert_empty   Job.search("nonexistent-token-xyz")
  end

  test "salary_range formats as currency Xk" do
    assert_equal "EUR 90k–EUR 130k", jobs(:rails_remote).salary_range
  end

  test "salary_range is nil when both salaries missing" do
    assert_nil jobs(:devops_onsite).salary_range
  end
end
