defmodule StartupTasks do
  @moduledoc """
  This module is used to run startup tasks for the application
  such as migrations, and other kind of one off required setup
  """

  require Logger

  @app :hatatitla
  def run do
    Logger.info(IO.ANSI.format([:bright, :yellow, "-> Running startup tasks..."]))

    migrate()

    Logger.info(IO.ANSI.format([:bright, :yellow, "-> Startup tasks completed."]))
  end

  def migrate do
    Logger.info(IO.ANSI.format([:bright, :blue, "--> Starting database migrations..."]))
    load_app()

    for repo <- repos() do
      {:ok, _, _} =
        Ecto.Migrator.with_repo(repo, &Ecto.Migrator.run(&1, :up, all: true))
    end

    Logger.info(IO.ANSI.format([:bright, :blue, "--> Database migrations completed."]))
  end

  def rollback(repo, version) do
    load_app()

    {:ok, _, _} =
      Ecto.Migrator.with_repo(repo, &Ecto.Migrator.run(&1, :down, to: version))
  end

  defp repos do
    domains()
    |> Enum.flat_map(fn domain ->
      domain
      |> Ash.Domain.Info.resources()
      |> Enum.map(&AshPostgres.DataLayer.Info.repo/1)
      |> Enum.reject(&is_nil/1)
    end)
    |> Enum.uniq()
  end

  defp domains do
    Application.fetch_env!(@app, :ash_domains)
  end

  defp load_app do
    Application.load(@app)
  end
end
