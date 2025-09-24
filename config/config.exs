import Config

config :ash_graphql,
  authorize_update_destroy_with_error?: true,
  json_type: :json

config :ash_authentication, :bypass_require_interaction_for_confirmation?, true
config :hatatitla, ecto_repos: [Hatatitla.Repo]

config :ash,
  allow_forbidden_field_for_relationships_by_default?: true,
  include_embedded_source_by_default?: false,
  show_keysets_for_all_actions?: false,
  default_page_type: :keyset,
  policies: [no_filter_static_forbidden_reads?: false],
  keep_read_action_loads_when_loading?: false,
  default_actions_require_atomic?: true,
  read_action_after_action_hooks_in_order?: true,
  bulk_actions_default_to_errors?: true

config :spark,
  formatter: [
    remove_parens?: true,
    "Ash.Resource": [
      section_order: [
        :authentication,
        :tokens,
        :graphql,
        :postgres,
        :resource,
        :code_interface,
        :actions,
        :policies,
        :pub_sub,
        :preparations,
        :changes,
        :validations,
        :multitenancy,
        :attributes,
        :relationships,
        :calculations,
        :aggregates,
        :identities
      ]
    ],
    "Ash.Domain": [section_order: [:graphql, :resources, :policies, :authorization, :domain, :execution]]
  ]

# Tells Ash about domain, which is used to find available resource and actions
config :hatatitla, :ash_domains, [Hatatitla.Spaces, Hatatitla.Accounts]

# Configures the phoenix endpoint
config :hatatitla, HatatitlaWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [json: HatatitlaWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: Hatatitla.PubSub

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# Configures the logger
config :logger, :console,
  level: :warn,
  colors: [
    enabled: false
  ],
  format: {Hatatitla.Logger, :format},
  metadata: [:mfa, :line, :request_id, :reason]

import_config "#{config_env()}.exs"
import_config "version.exs"
