class ProfilesController < ApplicationController
  before_action :load_profile

  def show; end

  def edit; end

  def update
    if @profile.update(profile_params)
      redirect_to profile_path, notice: "Profile updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def load_profile
    @profile = CandidateProfile.instance
  end

  def profile_params
    permitted = params.require(:candidate_profile).permit(
      :full_name, :email, :phone, :location, :headline,
      :summary, :base_resume, :years_experience,
      :skills_raw, :desired_roles_raw
    )
    permitted[:skills]        = split_csv(permitted.delete(:skills_raw))        if permitted.key?(:skills_raw)
    permitted[:desired_roles] = split_csv(permitted.delete(:desired_roles_raw)) if permitted.key?(:desired_roles_raw)
    permitted
  end

  def split_csv(str)
    str.to_s.split(",").map(&:strip).reject(&:blank?)
  end
end
