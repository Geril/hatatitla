defmodule Hatatitla.Accounts.User.Changes.JoinSpaceAfterRegistration do
  @moduledoc """
  Automatically joins a user to a space after successful registration.
  - If space joining fails, the entire transaction (registration) fails,
  due to usage of `Ash.Changeset.after_action/2`.
  """

  alias Ash.Error.Changes.InvalidAttribute
  use Ash.Resource.Change

  @impl true
  def change(changeset, _opts, _context) do
    # This runs BEFORE the user is created - we get the space argument
    space_input = Ash.Changeset.get_argument(changeset, :space)

    if space_input do
      # Extract space_id and space_code from the nested input
      space_id = Map.get(space_input, "id") || Map.get(space_input, :id)
      space_code = Map.get(space_input, "code") || Map.get(space_input, :code)

      Ash.Changeset.after_action(changeset, fn _changeset, user ->
        join_user_to_space(user, space_id, space_code)
      end)
    else
      changeset
    end
  end

  defp join_user_to_space(user, space_id, space_code) do
    case Hatatitla.Spaces.join_space(space_id, user.id, space_code) do
      {:ok, _membership} ->
        # Space join successful - return the user unchanged
        {:ok, user}

      {:error, _reason} ->
        # Error occured - fail the entire changeset
        # User won't be created if space join fails
        {:error,
         InvalidAttribute.exception(
           field: :space,
           message: "Failed to join space (could be invalid ID or code)"
         )}
    end
  end
end
