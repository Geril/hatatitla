defmodule Hatatitla.Shared.Enums.SpaceRole do
  @moduledoc """
  Enum type for space roles.
  Defines the possible roles a user can have within a space.
  """

  use Ash.Type.Enum,
    values: [
      admin: [description: "Full access to all space members with edit permissions."],
      manager: [description: "Full access to all space members with view permissions."],
      member: [description: "Default role with standard access."]
    ]

  def graphql_type(_), do: :space_role
  def storage_type(), do: :space_role
end
