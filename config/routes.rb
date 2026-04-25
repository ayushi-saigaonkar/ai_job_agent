Rails.application.routes.draw do
  root "dashboard#show"

  resource  :profile, only: [:show, :edit, :update]
  resources :jobs,    only: [:index, :show]

  # Slice 2 will add: nested job_match, score_all, BulkScoreJobsJob
  # Slice 3 will add: nested cover_letter
  # Slice 4 will add: applications#index, nested application

  get "up" => "rails/health#show", as: :rails_health_check
end
