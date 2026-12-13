import Config

# Configure your database
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :one_topic, OneTopic.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "one_topic_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :one_topic, OneTopicWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "4UC01Jdv8JPOF0k7WT8hKcQUZvSV6DCc/2u7k8zX6CHm/VyNG+vSpMBV9z+tJi2J",
  server: false

# In test we don't send emails
config :one_topic, OneTopic.Mailer, adapter: Swoosh.Adapters.Test

# Do not fetch external og:image pages or run background autopilot during tests.
config :one_topic,
  news_images_async: false,
  autopilot_enabled: false

# Disable live OpenCode API key in tests unless explicitly configured per-test.
config :one_topic, :ai_brief,
  api_key: nil,
  base_url: "https://opencode.ai/inference/go/openai/v1",
  model: "deepseek-v4.1-flash"

# Disable swoosh api client as it is only required for production adapters
config :swoosh, :api_client, false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Enable helpful, but potentially expensive runtime checks
config :phoenix_live_view,
  enable_expensive_runtime_checks: true

# Sort query params output of verified routes for robust url comparisons
config :phoenix,
  sort_verified_routes_query_params: true
