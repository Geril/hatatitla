defmodule Hatatitla.Spaces.SpaceMembership do
  @moduledoc """
  Represents the membership of a user in a space.
  This is the junction resource (table) between users and spaces.
  Each user is assigned a role within the space, which determines their permissions.
  """

  alias Hatatitla.Shared.Enums

  use Ash.Resource,
    otp_app: :hatatitla,
    domain: Hatatitla.Spaces,
    data_layer: AshPostgres.DataLayer,
    authorizers: [Ash.Policy.Authorizer],
    extensions: [AshGraphql.Resource]

  graphql do
    type :space_membership

    queries do
      get :space_membership_by_id, :read
    end

    mutations do
      create :space_membership_create, :create

      update :space_membership_update, :update

      update :space_membership_update_role, :update do
        description "Update role of the user in the space by a combination of space_id and user_id"
        identity :unique_space_membership
      end

      destroy :space_membership_delete, :destroy
    end
  end

  postgres do
    table "space_memberships"
    repo Hatatitla.Repo

    references do
      reference :space, on_delete: :delete, on_update: :update, deferrable: false
      reference :user, on_delete: :delete, on_update: :update, deferrable: false
    end
  end

  actions do
    defaults [:create, :read, :destroy]
    default_accept [:space_id, :user_id]

    update :update do
      description "Update the role of the user in the space"
      # Only role can be changed
      accept [:role]
    end
  end

  policies do
    policy action_type(:create) do
      description "Only admins are permitted to add users directly to spaces; regular users may join using the join action at the space entity after appropriate validation."
      forbid_if always()
    end

    policy action_type(:destroy) do
      description "Users can only leave spaces for themselves and space admins can remove users from their spaces"
      authorize_if expr(user_id == ^actor(:id))
      authorize_if {Hatatitla.Shared.Policy.SpaceMemberFilter, roles: [:admin]}
    end

    policy action_type(:read) do
      description "Space members can read their own memberships and space admins/managers can read memberships in their spaces"
      authorize_if expr(user_id == ^actor(:id))
      authorize_if {Hatatitla.Shared.Policy.SpaceMemberFilter, roles: [:admin, :manager]}
    end
  end

  attributes do
    uuid_primary_key :id

    attribute :role, Enums.SpaceRole do
      default :member
      allow_nil? false
      description "Role of the user in the space"
      public? true
    end

    timestamps()
  end

  relationships do
    belongs_to :space, Hatatitla.Spaces.Space do
      allow_nil? false
      writable? true
      public? true
    end

    belongs_to :user, Hatatitla.Accounts.User do
      allow_nil? false
      writable? true
      public? true
    end
  end

  identities do
    identity :unique_space_membership, [:user_id, :space_id]
  end
end
