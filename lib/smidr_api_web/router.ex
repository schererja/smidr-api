defmodule SmidrApiWeb.Router do
  use SmidrApiWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {SmidrApiWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", SmidrApiWeb do
    pipe_through :browser

    get "/", PageController, :home
  end

  scope "/api", SmidrApiWeb do
    pipe_through :api

    scope "/smidr" do
      post "/start", SmidrController, :start_build
      get "/builds", SmidrController, :list_builds
      get "/:build_id/status", SmidrController, :get_build_status
      get "/:build_id/logs", SmidrController, :get_logs
      get "/:build_id/artifacts", SmidrController, :list_artifacts
      post "/:build_id/cancel", SmidrController, :cancel_build
    end
  end

  # Other scopes may use custom stacks.
  # scope "/api", SmidrApiWeb do
  #   pipe_through :api
  # end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:smidr_api, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: SmidrApiWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
