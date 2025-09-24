import Config

if config_env() != :test do
  database_url =
    System.get_env("DATABASE_URL") ||
      raise """
      environment variable DATABASE_URL is missing.
      For example: ecto://USER:PASS@HOST/DATABASE
      """

  config :hatatitla, Hatatitla.Repo,
    ssl: "DATABASE_USE_SSL" |> System.get_env("true") |> String.to_atom(),
    url: database_url,
    pool_size: String.to_integer(System.get_env("POOL_SIZE") || "10")

  config :hatatitla, :dns_cluster_query, System.get_env("DNS_CLUSTER_QUERY")

  config :hatatitla,
    token_signing_secret:
      System.get_env("TOKEN_SIGNING_SECRET") || raise("Missing environment variable `TOKEN_SIGNING_SECRET`!")

  config :hatatitla, HatatitlaWeb.Endpoint,
    http: [
      ip: {0, 0, 0, 0, 0, 0, 0, 0},
      port: "PORT" |> System.get_env("4000") |> String.to_integer()
    ],
    secret_key_base: System.fetch_env!("SECRET_KEY_BASE")
end
