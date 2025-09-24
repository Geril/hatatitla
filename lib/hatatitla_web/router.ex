defmodule HatatitlaWeb.Router do
  use HatatitlaWeb, :router

  use AshAuthentication.Phoenix.Router

  import AshAuthentication.Plug.Helpers
  @enable_graphiql System.get_env("ENABLE_GRAPHIQL", "true")

  pipeline :browser do
    plug(:load_from_session)
  end

  pipeline :graphql do
    plug(:accepts, ["json"])
    plug(:load_from_bearer)
    plug(:set_actor, :user)
    plug(AshGraphql.Plug)
  end

  pipeline :api do
    plug(:accepts, ["json"])
    plug(:load_from_bearer)
    plug(:set_actor, :user)
  end

  scope "/graphql" do
    pipe_through([:graphql])
    forward("/", Absinthe.Plug, schema: Module.concat(["HatatitlaWeb.GraphqlSchema"]))
  end

  if @enable_graphiql == "true" do
    scope "/graphiql" do
      pipe_through([:graphql])

      forward("/", Absinthe.Plug.GraphiQL,
        schema: Module.concat(["HatatitlaWeb.GraphqlSchema"]),
        socket: Module.concat(["HatatitlaWeb.GraphqlSocket"]),
        interface: :playground
      )
    end
  end

  # Enable LiveDashboard in development
  if Application.compile_env(:hatatitla, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through([:fetch_session, :protect_from_forgery])

      live_dashboard("/dashboard", metrics: HatatitlaWeb.Telemetry)
    end
  end
end
