class DashboardController < ApplicationController
  def show
    @profile     = CandidateProfile.first
    @jobs_count  = Job.count
    @recent_jobs = Job.recent.limit(5)
  end
end
