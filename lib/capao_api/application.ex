defmodule CapaoApi.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      CapaoApiWeb.Telemetry,
      CapaoApi.Repo,
      {DNSCluster, query: Application.get_env(:capao_api, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: CapaoApi.PubSub},
      # Start a worker by calling: CapaoApi.Worker.start_link(arg)
      # {CapaoApi.Worker, arg},
      # Start to serve requests, typically the last entry
      CapaoApiWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: CapaoApi.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    CapaoApiWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
