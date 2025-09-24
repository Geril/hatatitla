defmodule Hatatitla.Accounts.User.Actions.ResendVerificationEmail do
  @moduledoc """
  Manual action for resending verification emails to unconfirmed users.

  This action provides a way to resend verification emails with partial security
  considerations. While it doesn't reveal user existence, it does inform when
  a user is already confirmed.

  ## Security Features
  - Does not reveal whether a user exists in the system
  - Returns consistent success response for non-existent users

  ## Error Handling
  - Returns validation error when user is already confirmed
  - Provides clear feedback for already verified accounts
  """

  alias Ash.Error.Changes.InvalidAttribute
  alias Hatatitla.Accounts.User
  alias Hatatitla.Accounts.User.Senders.SendNewUserConfirmationEmail
  alias AshAuthentication.{AddOn.Confirmation, Info}

  @doc """
  Executes the resend verification email action.

  ## Parameters
  - `input` - Action input containing the email address
  - `_opts` - Action options (unused)
  - `context` - Execution context containing tenant and other metadata

  ## Returns
  - `:ok` - Email sent successfully or user doesn't exist (for security)
  - `{:error, error}` - User is already confirmed or system-level errors

  ## Examples
      iex> run(%{arguments: %{email: "user@example.com"}}, [], context)
      :ok

      iex> run(%{arguments: %{email: "confirmed@example.com"}}, [], context)
      {:error, %Ash.Error.Changes.InvalidAttribute{message: "User is already confirmed"}}
  """
  def run(input, _opts, context) do
    email = input.arguments.email

    case find_user_by_email(email) do
      {:ok, nil} ->
        # Security: Don't reveal user existence
        :ok

      {:ok, user} ->
        process_verification_request(user, context)

      {:error, error} ->
        {:error, error}
    end
  end

  defp find_user_by_email(email) do
    User
    |> Ash.Query.for_read(:get_by_email, %{email: email})
    |> Ash.read_one(authorize?: false)
  end

  defp process_verification_request(user, context) do
    with :ok <- validate_user_not_confirmed(user),
         {:ok, token} <- generate_verification_token(user, context),
         :ok <- send_verification_email(user, token) do
      :ok
    else
      {:error, :already_confirmed} ->
        handle_already_confirmed_error()

      {:error, error} ->
        {:error, error}
    end
  end

  defp validate_user_not_confirmed(user) do
    case user.confirmed_at do
      nil -> :ok
      _ -> {:error, :already_confirmed}
    end
  end

  defp generate_verification_token(user, context) do
    strategy = Info.strategy!(User, :confirm_new_user)

    changeset =
      user
      |> Ash.Changeset.new()
      |> Ash.Changeset.for_update(:confirm, %{})

    Confirmation.confirmation_token(
      strategy,
      changeset,
      user,
      Ash.Context.to_opts(context)
    )
  end

  defp send_verification_email(user, token) do
    SendNewUserConfirmationEmail.send(user, token, [])
    :ok
  end

  defp handle_already_confirmed_error do
    error =
      InvalidAttribute.exception(
        field: :email,
        message: "User is already confirmed"
      )

    {:error, error}
  end
end
