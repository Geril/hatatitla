defmodule Hatatitla.Secrets do
  @moduledoc false

  use AshAuthentication.Secret

  def secret_for(
        [:authentication, :tokens, :signing_secret],
        Hatatitla.Accounts.User,
        _opts,
        _context
      ) do
    Application.fetch_env(:hatatitla, :token_signing_secret)
  end
end
