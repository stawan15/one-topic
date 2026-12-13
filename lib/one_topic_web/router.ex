defmodule OneTopicWeb.Router do
  use OneTopicWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug OneTopicWeb.Plugs.Locale
    plug :put_root_layout, html: {OneTopicWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :admin_auth do
    plug OneTopicWeb.AdminAuth
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", OneTopicWeb do
    get "/health", HealthController, :index
  end

  scope "/", OneTopicWeb do
    pipe_through :browser

    live "/", NewsLive, :index
    live "/brief", TodayLive, :index
    live "/topics/:slug", TopicLive, :show
    live "/subscribe", SubscribeLive, :index
    get "/locale/:locale", LocaleController, :set
    get "/confirm/:token", SubscriberController, :confirm
    get "/unsubscribe/:token", SubscriberController, :unsubscribe
  end

  scope "/admin", OneTopicWeb.Admin do
    pipe_through [:browser, :admin_auth]

    live_session :admin, on_mount: [{OneTopicWeb.AdminAuth, :default}] do
      live "/", TopicIndexLive, :index
      live "/candidates", CandidateLive, :index
      live "/settings", SettingsLive, :index
      live "/topics/new", TopicFormLive, :new
      live "/topics/:id/edit", TopicFormLive, :edit
    end
  end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:one_topic, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: OneTopicWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
