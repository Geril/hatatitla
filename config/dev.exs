import Config

# Configure your database
config :hatatitla, Hatatitla.Repo,
  pool_size: 10,
  show_sensitive_data_on_connection_error: true,
  log: false

config :hatatitla, HatatitlaWeb.Endpoint,
  # Binding to loopback ipv4 address prevents access from other machines.
  # Change to `ip: {0, 0, 0, 0}` to allow access from other machines.
  http: [ip: {127, 0, 0, 1}, port: 4000],
  check_origin: false,
  code_reloader: true,
  debug_errors: false,
  watchers: []

# Do not include metadata nor timestamps in development logs
config :logger, :console,
  level: :debug,
  colors: [
    enabled: true
  ],
  format: "[$level] $message\n"

# Set a higher stacktrace during development. Avoid configuring such
# in production as building large stacktraces may be expensive.
config :phoenix, :stacktrace_depth, 20

# Initialize plugs at runtime for faster development compilation
config :phoenix, :plug_init_mode, :runtime

config :ash_graphql, :policies, show_policy_breakdowns?: true
