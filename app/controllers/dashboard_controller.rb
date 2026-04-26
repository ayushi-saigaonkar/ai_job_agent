class DashboardController < ApplicationController
  def show
    @profile      = CandidateProfile.first
    @jobs_count   = Job.count
    @scored_count = JobMatch.count
    @top_matches  = Job.joins(:job_match).order(Arel.sql("job_matches.score DESC")).limit(5)
    @recent_jobs  = Job.recent.limit(5)
    @prompt_tokens     = JobMatch.sum(:prompt_tokens)
    @completion_tokens = JobMatch.sum(:completion_tokens)
    @cached_tokens     = JobMatch.sum(:cached_input_tokens)
    @apps_by_status    = Application.group(:status).count  # keys are string statuses ("saved", "applied", ...)
  end
end
