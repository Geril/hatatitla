defmodule Hatatitla.Accounts.User.Types.UserSpaceJoinInput do
  @moduledoc """
  Input type for space joining parameters during user registration.
  """

  use Ash.Type.NewType,
    subtype_of: :map,
    constraints: [
      fields: [
        id: [
          type: :uuid,
          allow_nil?: false
        ],
        code: [
          type: :string,
          allow_nil?: true
        ]
      ]
    ]

  def graphql_input_type(_), do: :user_space_join_input
end
