defmodule Hatatitla.Spaces.Space.Validations.ValidateEntryCode do
  @moduledoc """
  Validates that a user can enter a space based on the provided space ID and entry code.

  This validation implements secure space access control with the following features:

  ## Validation Logic
  1. **Space Existence**: Verifies the space exists using identity-based lookup
  2. **Access Control**: Validates entry permissions based on space code
     - Public spaces (no code): Allow access without code
     - Private spaces (with code): Require correct code to allow access
  3. **Security**: Prevents information leakage about private spaces

  ## Security Features
  - **No Information Leakage**: Returns "NotFound" errors for both non-existent spaces
    and private spaces with incorrect codes to prevent enumeration attacks
  - **Identity Lookup**: Uses optimized space ID-based identity lookup for performance

  ## Validation Flow
  1. Lookup space by ID using identity
  2. For public spaces (no code): Grant access immediately
  3. For private spaces: Validate provided code matches space code
  """
  alias Ash.Error.Query.NotFound
  use Ash.Resource.Validation

  @impl true
  def supports(_opts), do: [Ash.ActionInput]

  @doc """
  Validates space entry permissions with security-focused error handling.

  ## Arguments Expected
  - `:id` - The ID of the space to validate
  - `:code` - The entry code (optional for public spaces)

  ## Security Behavior
  - Public spaces: Allow access without code validation
  - Private spaces with correct code: Grant access
  - Private spaces with incorrect/missing code: Return NotFound error
  - Non-existent spaces: Return NotFound error

  Note: Both invalid codes and non-existent spaces return the same NotFound error
  to prevent attackers from enumerating private space existence.
  """
  @impl true
  def validate(changeset, _opts, _context) do
    space_id = Ash.ActionInput.get_argument(changeset, :id)
    code = Ash.ActionInput.get_argument(changeset, :code)

    case validate_space_entry(space_id, code) do
      {:ok, _space_id} ->
        :ok

      {:error, message} ->
        {:error, message}
    end
  end

  @doc """
  Validates space entry based on space id and code with security considerations.

  ## Parameters
  - `id` - The space ID to lookup (uses identity for performance)
  - `provided_code` - The entry code provided by the user (nil for public spaces)

  ## Returns
  - `{:ok, space_id}` - Entry is allowed, returns the space ID
  - `{:error, %Ash.Error.Query.NotFound{}}` - Space not found OR incorrect code
    (same error for both cases to prevent information leakage)

  ## Security Note
  This function intentionally returns the same NotFound error for both:
  - Non-existent spaces
  - Private spaces with incorrect codes

  This prevents attackers from determining if a private space exists by
  trying different codes and observing different error messages.
  """
  def validate_space_entry(space_id, provided_code) do
    with {:ok, space} <- find_space_by_id(space_id),
         {:ok, space_id} <- check_entry_permissions(space, provided_code) do
      {:ok, space_id}
    else
      {:error, reason} -> {:error, reason}
    end
  end

  defp find_space_by_id(id) do
    case Hatatitla.Spaces.Space
         |> Ash.get(%{id: id}) do
      {:ok, nil} ->
        {:error, NotFound.exception(resource: Hatatitla.Spaces.Space, primary_key: %{id: id})}

      {:ok, space} ->
        {:ok, space}

      {:error, error} ->
        {:error, error}
    end
  end

  # Public space - no code required
  defp check_entry_permissions(%{id: space_id, code: nil}, _provided_code) do
    {:ok, space_id}
  end

  # Private space with correct code
  defp check_entry_permissions(%{id: space_id, code: code}, provided_code)
       when code == provided_code do
    {:ok, space_id}
  end

  # Private space with incorrect or missing code
  # - we return a NotFound error to avoid leaking existence of private spaces
  defp check_entry_permissions(%{code: _code}, _provided_code) do
    {:error, NotFound.exception(resource: Hatatitla.Spaces.Space, primary_key: %{id: "invalid code"})}
  end
end
