defmodule Hatatitla.Accounts do
  @moduledoc false

  use Ash.Domain,
    otp_app: :hatatitla,
    extensions: [AshGraphql.Domain]

  graphql do
    root_level_errors? true
  end

  resources do
    resource Hatatitla.Accounts.Token
    resource Hatatitla.Accounts.User
  end
end
