Rails.application.routes.draw do
  resource :session, only: %i[new create destroy]
  resource :registration, only: %i[new create]

  resources :checklists do
    resources :assignments, only: %i[new create], controller: "checklist_assignments"
    resources :questions, only: %i[new create edit update destroy] do
      patch :move, on: :member
    end
  end

  resources :assignments, only: %i[index show] do
    post :start, on: :member
    patch :save_draft, on: :member
    patch :complete, on: :member
  end
  resources :owned_assignments, only: %i[index show]

  resources :activity_logs, only: :index

  get "up" => "rails/health#show", as: :rails_health_check

  root "checklists#index"
end
