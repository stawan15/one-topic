defmodule OneTopic.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children =
      [
        OneTopicWeb.Telemetry,
        OneTopic.Repo,
        {DNSCluster, query: Application.get_env(:one_topic, :dns_cluster_query) || :ignore},
        {Phoenix.PubSub, name: OneTopic.PubSub},
        {Task.Supervisor, name: OneTopic.TaskSupervisor}
      ] ++
        autopilot_children() ++
        [
          # Start to serve requests, typically the last entry
          OneTopicWeb.Endpoint
        ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: OneTopic.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    OneTopicWeb.Endpoint.config_change(changed, removed)
    :ok
  end

  defp autopilot_children do
    if Application.get_env(:one_topic, :autopilot_enabled, true) do
      [OneTopic.News.Autopilot]
    else
      []
    end
  end
end
