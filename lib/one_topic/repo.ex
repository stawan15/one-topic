defmodule OneTopic.Repo do
  use Ecto.Repo,
    otp_app: :one_topic,
    adapter: Ecto.Adapters.Postgres
end
