class JobMatchesController < ApplicationController
  # Sync scoring of a single job. Cheap (one Claude call), so no need to enqueue.
  def create
    job = Job.find(params[:job_id])

    Claude::Matcher.new.call(job: job)
    job.reload  # pick up the new job_match association

    respond_to do |format|
      format.turbo_stream {
        render turbo_stream: [
          turbo_stream.replace(
            ActionView::RecordIdentifier.dom_id(job, :score_badge),
            partial: "jobs/score_badge",
            locals:  { job: job, match: job.job_match }
          ),
          turbo_stream.replace(
            ActionView::RecordIdentifier.dom_id(job, :match_panel),
            partial: "jobs/match_panel",
            locals:  { job: job, match: job.job_match }
          )
        ]
      }
      format.html { redirect_to job }
    end
  end
end
