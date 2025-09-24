defmodule Hatatitla.Spaces.Space do
  @moduledoc """
  Represents a space in the Hatatitla application.
  A space is a collaborative area where users can join, share content, and interact.
  One can think of it as a user group.
  """

  # Maximum allowed length for the `external_url` attribute.
  # This is set to 2083 characters to ensure compatibility with common URL length limits.
  #   - IE compatibility limit: 2083 characters
  #   - More generous limit: 4096 characters
  @max_url_length 2083

  use Ash.Resource,
    otp_app: :hatatitla,
    domain: Hatatitla.Spaces,
    data_layer: AshPostgres.DataLayer,
    authorizers: [Ash.Policy.Authorizer],
    extensions: [AshGraphql.Resource]

  import Hatatitla.Shared.Actions
  import Hatatitla.Shared.Attributes

  graphql do
    type :space

    queries do
      get :space_by_id, :read
    end

    mutations do
      create :space_create, :create
      update :space_update, :update
      destroy :space_delete, :destroy
      action :space_join, :join
    end
  end

  postgres do
    table "spaces"
    repo Hatatitla.Repo
  end

  actions do
    defaults [:read, :update, :destroy]
    default_accept [:name, :slug, :desc, :external_url, :code]

    create :create do
      slug_change(from: :name)
    end

    action :join, :boolean do
      description "Join a space using ID and entry code (if required)"

      argument :id, :string do
        allow_nil? false
        description "The ID of the space to join"
      end

      argument :code, :string do
        allow_nil? true
        description "Entry code for private spaces (not required for public spaces)"
      end

      argument :user_id, :uuid do
        allow_nil? false
        description "ID of the user joining the space"
      end

      # Validate space entry permissions
      validate Hatatitla.Spaces.Space.Validations.ValidateEntryCode

      # Enter the space by creating a membership
      run Hatatitla.Spaces.Space.Actions.Join
    end
  end

  policies do
    policy action([:read, :join]) do
      authorize_if always()
    end

    policy action_type([:create, :update, :destroy]) do
      description "Only admins are permitted to create, update, or delete spaces."
      forbid_if always()
    end
  end

  attributes do
    uuid_primary_key :id

    name_and_slug()
    desc_rich()

    attribute :external_url, :string do
      description "External URL for the space. If not provided we assume it's internal and url at the frontend is generated from the slug."
      allow_nil? true
      public? true

      constraints match: ~r/^https?:\/\/.+/,
                  # Basic URL validation
                  max_length: @max_url_length
    end

    attribute :code, :string do
      description "The entry code to the space. If not provided, the space is treated as public."
      allow_nil? true
      public? false
      constraints max_length: 10
    end

    timestamps()
  end

  relationships do
    has_many :memberships, Hatatitla.Spaces.SpaceMembership do
      public? true
    end

    many_to_many :members, Hatatitla.Accounts.User do
      through Hatatitla.Spaces.SpaceMembership
      public? true
    end
  end

  calculations do
    # Determines if the space is public (i.e., has no entry code).
    calculate :is_public, :boolean, expr: is_nil(ref(:code)) do
      description "Indicates if the space is public (no entry code required)."
      public? true
      allow_nil? false
    end
  end

  identities do
    identity :unique_slug, [:slug]
    identity :unique_external_url, [:external_url]
  end
end
