# Nested under jobs (resource :application). Handles both first-time creation
# (Save / Mark Applied) and subsequent status changes from the Kanban or the
# job page.
class JobApplicationsController < ApplicationController
  before_action :load_job

  def create
    app = Application.find_or_initialize_by(job: @job)
    app.candidate_profile = CandidateProfile.instance
    app.status            = (params[:status].presence || "saved")
    app.notes             = params[:notes] if params.key?(:notes)
    app.save!

    respond_with_app(app)
  end

  def update
    app = @job.application or return head(:not_found)
    app.assign_attributes(application_params)
    app.save!

    respond_with_app(app)
  end

  private

  def load_job
    @job = Job.find(params[:job_id])
  end

  def application_params
    params.require(:application).permit(:status, :notes)
  end

  def respond_with_app(app)
    @job.reload
    respond_to do |format|
      format.turbo_stream {
        render turbo_stream: turbo_stream.replace(
          ActionView::RecordIdentifier.dom_id(@job, :app_panel),
          partial: "applications/job_panel",
          locals:  { job: @job, application: app }
        )
      }
      format.html { redirect_to(params[:return_to].presence || @job) }
    end
  end
end
