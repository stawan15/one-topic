import Config

# config/runtime.exs is executed for all environments, including
# during releases. It is executed after compilation and before the
# system starts, so it is typically used to load production configuration
# and secrets from environment variables or elsewhere. Do not define
# any compile-time configuration in here, as it won't be applied.
# The block below contains prod specific runtime configuration.

# ## Using releases
#
# If you use `mix release`, you need to explicitly enable the server
# by passing the PHX_SERVER=true when you start it:
#
#     PHX_SERVER=true bin/one_topic start
#
# Alternatively, you can use `mix phx.gen.release` to generate a `bin/server`
# script that automatically sets the env var above.
if System.get_env("PHX_SERVER") do
  config :one_topic, OneTopicWeb.Endpoint, server: true
end

config :one_topic, OneTopicWeb.Endpoint,
  http: [port: String.to_integer(System.get_env("PORT", "4000"))]

admin_password =
  System.get_env("ADMIN_PASSWORD") ||
    if config_env() == :prod do
      raise """
      environment variable ADMIN_PASSWORD is missing.
      Set a strong password for the /admin area.
      """
    else
      "admin"
    end

config :one_topic, :admin_auth,
  username: System.get_env("ADMIN_USER", "admin"),
  password: admin_password

config :one_topic, :mail_from, System.get_env("MAIL_FROM", "hello@one-topic.example")

config :one_topic, :ai_brief,
  api_key: System.get_env("OPENCODE_API_KEY") || System.get_env("OPENCODE_GO_API_KEY"),
  base_url: System.get_env("OPENCODE_BASE_URL", "https://opencode.ai/inference/go/openai/v1"),
  model: System.get_env("OPENCODE_MODEL", "deepseek-v4.1-flash"),
  receive_timeout: 60_000

if config_env() == :prod do
  database_url =
    System.get_env("DATABASE_URL") ||
      raise """
      environment variable DATABASE_URL is missing.
      For example: ecto://USER:PASS@HOST/DATABASE
      """

  # Normalize Neon / managed PostgreSQL query parameters so Postgrex accepts
  # copy-pasted URLs like `?sslmode=require&channel_binding=require` and
  # transaction-pooled `-pooler` hosts out of the box.
  db_uri = URI.parse(database_url)
  db_query = URI.decode_query(db_uri.query || "")
  db_host = db_uri.host || ""

  clean_query =
    db_query
    |> Map.drop(["sslmode", "channel_binding"])
    |> case do
      empty when map_size(empty) == 0 -> nil
      rest -> URI.encode_query(rest)
    end

  clean_database_url = URI.to_string(%{db_uri | query: clean_query})

  database_ssl? =
    System.get_env("DATABASE_SSL") in ~w(true 1) or
      Map.get(db_query, "sslmode") in ~w(require verify-ca verify-full) or
      String.ends_with?(db_host, ".neon.tech")

  channel_binding_opt =
    case Map.get(db_query, "channel_binding") do
      "require" -> [channel_binding: :require]
      "prefer" -> [channel_binding: :prefer]
      "disable" -> [channel_binding: :disable]
      _ -> []
    end

  prepare_opt =
    if System.get_env("DATABASE_PREPARE") == "unnamed" or String.contains?(db_host, "-pooler") do
      [prepare: :unnamed]
    else
      []
    end

  maybe_ipv6 = if System.get_env("ECTO_IPV6") in ~w(true 1), do: [:inet6], else: []

  repo_opts =
    [
      url: clean_database_url,
      pool_size: String.to_integer(System.get_env("POOL_SIZE") || "5"),
      socket_options: maybe_ipv6
    ] ++
      if(database_ssl?, do: [ssl: true], else: []) ++
      channel_binding_opt ++
      prepare_opt

  config :one_topic, OneTopic.Repo, repo_opts

  # The secret key base is used to sign/encrypt cookies and other secrets.
  # A default value is used in config/dev.exs and config/test.exs but you
  # want to use a different value for prod and you most likely don't want
  # to check this value into version control, so we use an environment
  # variable instead.
  raw_secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise """
      environment variable SECRET_KEY_BASE is missing.
      You can generate one by calling: mix phx.gen.secret
      """

  # Render Blueprint `generateValue: true` creates a 256-bit (44-char) base64 secret,
  # while Plug.Session requires >= 64 bytes. Deterministically stretch shorter secrets
  # with SHA-512 (86 base64 chars) so Render-generated values work securely out of the box.
  secret_key_base =
    if byte_size(raw_secret_key_base) >= 64 do
      raw_secret_key_base
    else
      :crypto.hash(:sha512, raw_secret_key_base) |> Base.encode64(padding: false)
    end

  host =
    System.get_env("PHX_HOST") ||
      System.get_env("RENDER_EXTERNAL_HOSTNAME") ||
      "example.com"

  check_origin_hosts =
    [
      System.get_env("PHX_HOST"),
      System.get_env("RENDER_EXTERNAL_HOSTNAME")
    ]
    |> Enum.filter(&(is_binary(&1) and &1 != ""))
    |> Enum.uniq()
    |> Enum.map(&"https://#{&1}")

  config :one_topic, :dns_cluster_query, System.get_env("DNS_CLUSTER_QUERY")

  endpoint_opts =
    [
      url: [host: host, port: 443, scheme: "https"],
      http: [
        # Enable IPv6 and bind on all interfaces.
        # Set it to  {0, 0, 0, 0, 0, 0, 0, 1} for local network only access.
        # See the documentation on https://hexdocs.pm/bandit/Bandit.html#t:options/0
        # for details about using IPv6 vs IPv4 and loopback vs public addresses.
        ip: {0, 0, 0, 0, 0, 0, 0, 0}
      ],
      secret_key_base: secret_key_base
    ] ++ if(check_origin_hosts != [], do: [check_origin: check_origin_hosts], else: [])

  config :one_topic, OneTopicWeb.Endpoint, endpoint_opts

  # ## SSL Support
  #
  # To get SSL working, you will need to add the `https` key
  # to your endpoint configuration:
  #
  #     config :one_topic, OneTopicWeb.Endpoint,
  #       https: [
  #         ...,
  #         port: 443,
  #         cipher_suite: :strong,
  #         keyfile: System.get_env("SOME_APP_SSL_KEY_PATH"),
  #         certfile: System.get_env("SOME_APP_SSL_CERT_PATH")
  #       ]
  #
  # The `cipher_suite` is set to `:strong` to support only the
  # latest and more secure SSL ciphers. This means old browsers
  # and clients may not be supported. You can set it to
  # `:compatible` for wider support.
  #
  # `:keyfile` and `:certfile` expect an absolute path to the key
  # and cert in disk or a relative path inside priv, for example
  # "priv/ssl/server.key". For all supported SSL configuration
  # options, see https://hexdocs.pm/plug/Plug.SSL.html#configure/1
  #
  # We also recommend setting `force_ssl` in your config/prod.exs,
  # ensuring no data is ever sent via http, always redirecting to https:
  #
  #     config :one_topic, OneTopicWeb.Endpoint,
  #       force_ssl: [hsts: true]
  #
  # Check `Plug.SSL` for all available options in `force_ssl`.

  # ## Configuring the mailer
  #
  # In production you need to configure the mailer to use a different adapter.
  # Here is an example configuration for Mailgun:
  #
  #     config :one_topic, OneTopic.Mailer,
  #       adapter: Swoosh.Adapters.Mailgun,
  #       api_key: System.get_env("MAILGUN_API_KEY"),
  #       domain: System.get_env("MAILGUN_DOMAIN")
  #
  # Most non-SMTP adapters require an API client. Swoosh supports Req, Hackney,
  # and Finch out-of-the-box. This configuration is typically done at
  # compile-time in your config/prod.exs:
  #
  #     config :swoosh, :api_client, Swoosh.ApiClient.Req
  #
  # See https://hexdocs.pm/swoosh/Swoosh.html#module-installation for details.

  # Send email over HTTP with Resend in production.
  config :swoosh, api_client: Swoosh.ApiClient.Req

  case System.get_env("RESEND_API_KEY") do
    nil ->
      IO.warn("RESEND_API_KEY is not set: confirmation and daily emails will not be delivered")

    api_key ->
      config :one_topic, OneTopic.Mailer,
        adapter: Swoosh.Adapters.Resend,
        api_key: api_key
  end
end
