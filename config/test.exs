import Config

config :hatatitla, token_signing_secret: "ZuA0kVvmhHkgpNLjrZstdIpCDpJ8fUbb"
config :bcrypt_elixir, log_rounds: 0
config :ash, disable_async?: true

config :hatatitla, Hatatitla.Repo,
  username: System.get_env("TEST_DATABASE_USER") || "hatatitla",
  password: System.get_env("TEST_DATABASE_PASS") || "hatatitla",
  hostname: System.get_env("TEST_DATABASE_HOST") || "localhost",
  port: System.get_env("TEST_DATABASE_PORT", "5432") |> String.to_integer(),
  database:
    (System.get_env("TEST_DATABASE_NAME") || "hatatitla_test") <>
      (System.get_env("MIX_TEST_PARTITION") || ""),
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: 10

config :hatatitla, HatatitlaWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  server: false

config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime
