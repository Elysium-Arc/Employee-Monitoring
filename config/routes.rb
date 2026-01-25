Rails.application.routes.draw do
  # Authentication
  devise_for :users, controllers: {
    sessions: "users/sessions",
    registrations: "users/registrations"
  }

  # Root path
  root "dashboard#index"

  # Dashboard
  get "dashboard", to: "dashboard#index"
  get "dashboard/manager", to: "dashboard#manager", as: :manager_dashboard
  get "dashboard/admin", to: "dashboard#admin", as: :admin_dashboard

  # Work Sessions
  resources :work_sessions, only: [ :index, :show ] do
    member do
      post :start
      post :pause
      post :resume
      post :complete
    end
    collection do
      post :start_new
    end
  end

  # Screenshots
  resources :screenshots, only: [ :index, :show, :create, :destroy ]

  # Time Entries (flexible time tracking)
  resources :time_entries, only: [ :index, :create, :update ] do
    member do
      post :stop
    end
  end

  # Tasks (full CRUD + member actions)
  resources :tasks do
    member do
      post :start_tracking
      post :stop_tracking
      post :complete
      post :assign
    end
  end

  # Projects (nested tasks for project context)
  resources :projects do
    resources :tasks, only: [ :index, :new, :create ]
  end

  # Departments (admin only)
  resources :departments

  # Users / Team Management
  resources :users, only: [ :index, :show, :edit, :update ] do
    member do
      get :activity
      get :screenshots
      post :toggle_active
    end
    resources :agent_tokens, only: [ :index, :create, :destroy ] do
      member do
        post :revoke
      end
    end
  end

  # Reports
  resources :reports, only: [ :index ] do
    collection do
      get :daily
      get :weekly
      get :employee
      get :department
      get :export
      get :timeline
    end
  end

  # Notifications
  resources :notifications, only: [ :index, :show ] do
    collection do
      post :mark_all_as_read
      get :dropdown
    end
    member do
      post :mark_as_read
    end
  end

  # Time Adjustments
  resources :time_adjustments do
    collection do
      get :pending
    end
    member do
      post :approve
      post :reject
    end
  end

  # Notification Settings
  resource :notification_settings, only: [ :show, :update ]

  # Settings
  resource :settings, only: [ :show, :update ] do
    get :profile
    patch :update_profile
    get :tokens
    get :notifications
    patch :update_notifications
    get :system, to: "settings#system"
    patch :update_system, to: "settings#update_system"
  end

  # API v1
  namespace :api do
    namespace :v1 do
      # Health check (no auth required)
      get "health", to: "health#show"

      # Authentication
      post "auth/login", to: "auth#login"
      delete "auth/logout", to: "auth#logout"

      # Get current user info
      get "me", to: "users#me"

      # Sessions
      resource :session, only: [], controller: "sessions" do
        post :start
        post :end, action: :end_session
        post :pause
        post :resume
        get :current
      end

      # Screenshots
      resources :screenshots, only: [ :create ] do
        collection do
          post :batch
        end
      end

      # Activities
      resources :activities, only: [ :create ] do
        collection do
          post :heartbeat
        end
      end

      # Tasks
      resources :tasks, only: [ :index ] do
        member do
          post :start
          post :stop
        end
      end
    end
  end

  # Sidekiq Web UI (admin only)
  require "sidekiq/web"
  require "sidekiq/cron/web"
  authenticate :user, ->(user) { user.admin? } do
    mount Sidekiq::Web => "/sidekiq"
  end

  # Health check
  get "up" => "rails/health#show", as: :rails_health_check
end
