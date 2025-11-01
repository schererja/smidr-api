defmodule SmidrApi.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    # Install a Logger translator to filter noisy GRPC connection refresh errors
    require Logger
    Logger.add_translator({SmidrApi.LoggerFilter, :translate})

    endpoint = Application.get_env(:smidr_api, SmidrApi.Smidr.Client.GRPC)[:endpoint] ||
      System.get_env("SMIDR_GRPC_ENDPOINT") || "smidr-server.ik8labs.local:50051"

    children = [
      SmidrApiWeb.Telemetry,
      SmidrApi.Repo,
      {DNSCluster, query: Application.get_env(:smidr_api, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: SmidrApi.PubSub},
      # Reusable gRPC channel (forces dns:// resolution to avoid nil lb_mod refresh)
      {SmidrApi.GRPCChannel, [endpoint: endpoint, connect_opts: [interceptors: []]]},
      # Start gRPC client supervisor for gRPC connections
      {GRPC.Client.Supervisor, []},
      # Start a worker by calling: SmidrApi.Worker.start_link(arg)
      # {SmidrApi.Worker, arg},
      # Start to serve requests, typically the last entry
      SmidrApiWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: SmidrApi.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    SmidrApiWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
