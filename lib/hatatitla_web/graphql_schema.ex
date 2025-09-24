defmodule HatatitlaWeb.GraphqlSchema do
  @moduledoc false

  use Absinthe.Schema

  use AshGraphql,
    domains: [Hatatitla.Accounts, Hatatitla.Spaces]

  import_types Absinthe.Plug.Types

  query do
    # Custom Absinthe queries can be placed here
  end

  mutation do
    # Custom Absinthe mutations can be placed here
  end

  subscription do
    # Custom Absinthe subscriptions can be placed here
  end
end
