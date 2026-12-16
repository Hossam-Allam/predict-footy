Rails.application.routes.draw do
  get "pages/about"
  devise_for :users, controllers: {
    omniauth_callbacks: "users/omniauth_callbacks",
    registrations: "users/registrations"
  }

  namespace :mobile do
    get "auth/github", to: "auth#github"
    get "auth/complete", to: "auth#complete"
    get "auth/exchange", to: "auth#exchange"
  end

  namespace :my do
    resource :default_prediction, only: :create
    resources :leagues, only: [ :index, :show, :new, :create ] do
      collection do
        post "join", to: "leagues#join", as: :join_league
      end
    end
    resources :predictions, only: [ :index, :show ]
  end

  resources :matches, only: [ :index, :show ] do
    resources :predictions, only: [ :new, :create, :update ]
  end

  root "matches#index"

  get "about", to: "pages#about"
end
