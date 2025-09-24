defmodule Hatatitla.Shared.Enums.UserRole do
  @moduledoc """
  Enum type for user roles.
  Defines the possible roles a user can have in the system.
  """

  use Ash.Type.Enum,
    values: [
      admin: [description: "Full access to all resources and actions."],
      user: [description: "Default role with standard access."],
      editor: [description: "Can manage content but has limited administrative privileges."]
    ]

  def graphql_type(_), do: :user_role
  def storage_type(), do: :user_role
end
