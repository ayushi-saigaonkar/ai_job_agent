class JobsController < ApplicationController
  def index
    @q      = params[:q]
    @skill  = params[:skill]
    @remote = ActiveModel::Type::Boolean.new.cast(params[:remote])

    scope = Job.recent
    scope = scope.search(@q)         if @q.present?
    scope = scope.with_skill(@skill) if @skill.present?
    scope = scope.remote_only        if @remote
    @jobs = scope

    @all_skills = Job.connection
                     .select_values("SELECT DISTINCT unnest(skills) FROM jobs ORDER BY 1")
  end

  def show
    @job = Job.find(params[:id])
  end
end
