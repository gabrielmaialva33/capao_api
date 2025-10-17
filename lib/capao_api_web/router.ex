defmodule CapaoApiWeb.Router do
  use CapaoApiWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
    plug CORSPlug, origin: ["http://localhost:5173", "http://localhost:4173"]
  end

  pipeline :auth do
    plug CapaoApiWeb.Auth.Pipeline
  end

  pipeline :ensure_auth do
    plug Guardian.Plug.EnsureAuthenticated
  end

  # Public routes (no authentication required)
  scope "/api", CapaoApiWeb do
    pipe_through :api

    # Authentication endpoints
    post "/auth/login", AuthController, :login
    post "/auth/refresh", AuthController, :refresh
  end

  # Protected routes (authentication required)
  scope "/api", CapaoApiWeb do
    pipe_through [:api, :auth, :ensure_auth]

    # Auth
    post "/auth/logout", AuthController, :logout

    # User Profile
    get "/users/me", UserController, :me
    put "/users/me", UserController, :update

    # Locations
    get "/locations", LocationController, :index
    get "/locations/:id", LocationController, :show

    # Checkins
    get "/checkins", CheckinController, :index
    post "/checkins", CheckinController, :create
    get "/checkins/stats", CheckinController, :stats

    # Leaderboard (public but requires auth)
    get "/users/leaderboard", UserController, :leaderboard
  end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:capao_api, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through [:fetch_session, :protect_from_forgery]

      live_dashboard "/dashboard", metrics: CapaoApiWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
