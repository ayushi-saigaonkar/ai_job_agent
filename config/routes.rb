Rails.application.routes.draw do
  root "dashboard#show"

  resource  :profile, only: [ :show, :edit, :update ]

  resources :jobs, only: [ :index, :show ] do
    resource :job_match,   only: [ :create ]
    resource :application, only: [ :create, :update ], controller: "job_applications"
    collection do
      post :score_all
    end
  end

  resources :applications, only: [ :index ]

  # Slice 3 (cover letters) deferred — add-later list in plan.

  get "up" => "rails/health#show", as: :rails_health_check
end
