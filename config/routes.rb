Rails.application.routes.draw do
  devise_for :users, skip: :all

  # Routes served by Devise controllers, which need the Devise scope. Sign up is
  # the API's own action; the rest are Devise's, under Devise's names, behind
  # /auth (#68). The links in e-mails open dashboard pages, which call these.
  devise_scope :user do
    post "auth/sign_up", to: "auth/registrations#create"
    get "auth/confirmation", to: "auth/confirmations#show"
    post "auth/confirmation", to: "auth/confirmations#create"
    post "auth/password", to: "auth/passwords#create"
    put "auth/password", to: "auth/passwords#update"
    put "auth", to: "auth/registrations#update"
  end

  post "auth/sign_in", to: "auth/sessions#create"
  delete "auth/sign_out", to: "auth/sessions#destroy"
  post "auth/refresh", to: "auth/tokens#refresh"
  get "auth/me", to: "auth/users#show"
  get "auth/api_tokens", to: "auth/api_tokens#index"
  post "auth/api_tokens", to: "auth/api_tokens#create"
  delete "auth/api_tokens/:id", to: "auth/api_tokens#destroy"

  post "manage/landing_pages", to: "landing_pages#create"
  get "manage/landing_pages", to: "landing_pages#index"
  get "manage/landing_pages/:id", to: "landing_pages#manage_show"
  patch "manage/landing_pages/:id", to: "landing_pages#update"
  delete "manage/landing_pages/:id", to: "landing_pages#destroy"
  get "landing_pages/:public_id", to: "landing_pages#show"

  resources :assets, only: %i[index show create destroy]

  # Resolved per request rather than captured here: routes are not redrawn when a
  # tool file changes, so mounting the object itself would pin the endpoint to
  # classes the reloader has already discarded.
  mount ->(env) { McpEndpoint.instance.call(env) }, at: "/mcp", as: :mcp

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Defines the root path route ("/")
  # root "posts#index"
end
