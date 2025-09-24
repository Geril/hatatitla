defmodule Hatatitla.Application do
  @moduledoc false

  require Logger
  use Application

  @impl true
  def start(_type, _args) do
    children = [
      Hatatitla.Repo,
      HatatitlaWeb.Telemetry,
      {DNSCluster, query: Application.get_env(:hatatitla, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Hatatitla.PubSub},
      HatatitlaWeb.Endpoint,
      {Absinthe.Subscription, HatatitlaWeb.Endpoint},
      AshGraphql.Subscription.Batcher,
      {AshAuthentication.Supervisor, [otp_app: :hatatitla]}
    ]

    opts = [strategy: :one_for_one, name: Hatatitla.Supervisor]
    {:ok, pid} = Supervisor.start_link(children, opts)

    StartupTasks.run()
    Logger.info(IO.ANSI.format([:bright, :green, "-> Application started with PID: #{inspect(pid)}"]))

    {:ok, pid}
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    HatatitlaWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
