defmodule Hatatitla.Spaces.Space.Actions.Join do
  @moduledoc """
  Handles the execution of space joining after validation has passed.

  This module creates a SpaceMembership record after the ValidateEntryCode
  validation has confirmed that the user is allowed to join the space.
  """

  use Ash.Resource.Actions.Implementation

  @doc """
  Creates a SpaceMembership for the validated user and space.

  ## Arguments Expected
  - `:id` - The ID of the space to join
  - `:user_id` - The ID of the user joining the space

  ## Returns
  - `{:ok, true}` with membership created
  - `{:error, changeset}` if membership creation fails
  """
  @impl true
  def run(input, _opts, _context) do
    user_id = Ash.ActionInput.get_argument(input, :user_id)
    space_id = Ash.ActionInput.get_argument(input, :id)

    case create_membership(user_id, space_id) do
      {:ok, _membership} ->
        {:ok, true}

      {:error, membership_changeset} ->
        {:error, membership_changeset}
    end
  end

  defp create_membership(user_id, space_id) do
    Hatatitla.Spaces.SpaceMembership
    |> Ash.Changeset.for_create(:create, %{
      user_id: user_id,
      space_id: space_id
    })
    # Safe to skip authorization here since we've validated entry
    |> Ash.create(authorize?: false)
  end
end
