require "test_helper"

class CandidateProfileTest < ActiveSupport::TestCase
  test "requires full_name and email" do
    p = CandidateProfile.new
    assert_not p.valid?
    assert_includes p.errors[:full_name], "can't be blank"
    assert_includes p.errors[:email],     "can't be blank"
  end

  test "email is unique (case-insensitive)" do
    dup = CandidateProfile.new(
      full_name: "Other",
      email:     candidate_profiles(:ayushi).email.upcase
    )
    assert_not dup.valid?
    assert_includes dup.errors[:email], "has already been taken"
  end

  test ".instance returns the seeded profile" do
    assert_equal candidate_profiles(:ayushi), CandidateProfile.instance
  end

  test ".instance raises when no profile exists" do
    Application.delete_all
    JobMatch.delete_all
    CandidateProfile.delete_all
    assert_raises(ActiveRecord::RecordNotFound) { CandidateProfile.instance }
  end
end
