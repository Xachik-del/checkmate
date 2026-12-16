Rails.application.routes.draw do
  resource :session, only: %i[new create destroy]
  resource :registration, only: %i[new create]

  resources :checklists do
    resources :questions, only: %i[new create edit update destroy] do
      patch :move, on: :member
    end
  end

  get "up" => "rails/health#show", as: :rails_health_check

  root "checklists#index"
end
