defmodule Hatatitla.Accounts.User.Validations.ValidateEmail do
  @moduledoc """
  Validates the email of the user based on age requirements.

  For users younger than the specified age requirement:
  - verification_email must be different from email (parent/guardian email)

  For users at or above the age requirement:
  - verification_email must match email

  This validation is intentionally non-atomic due to its complexity,
  requiring age calculation and conditional logic across multiple attributes.
  """

  use Ash.Resource.Validation

  @impl true
  def validate(changeset, [parent_email_age_requirement: parent_email_age_requirement], _context) do
    email = get_attribute_or_existing(changeset, :email)
    verification_email = get_attribute_or_existing(changeset, :verification_email)
    birthdate = get_attribute_or_existing(changeset, :birthdate)

    case calculate_age_from_birthdate(birthdate) do
      age when age < parent_email_age_requirement ->
        validate_underage_emails(email, verification_email, parent_email_age_requirement)

      # nil ->
      #   validate_adult_emails(email, verification_email)

      _age ->
        validate_adult_emails(email, verification_email)
    end
  end

  # Validate emails for users under age requirement (must be different)
  defp validate_underage_emails(email, verification_email, age_requirement) do
    if email == verification_email do
      {:error,
       field: :verification_email,
       message: "Users under #{age_requirement} must provide a different verification email (parent/guardian email)"}
    else
      :ok
    end
  end

  # Validate emails for users at or above age requirement (must match)
  defp validate_adult_emails(email, verification_email) do
    if email != verification_email do
      {:error, field: :verification_email, message: "Verification email must match your email address"}
    else
      :ok
    end
  end

  # Helper function to get attribute from changeset or existing data
  defp get_attribute_or_existing(changeset, attribute) do
    Ash.Changeset.get_attribute(changeset, attribute) ||
      get_from_existing_data(changeset, attribute)
  end

  # Safely get attribute from existing data
  defp get_from_existing_data(%{data: data}, attribute) when not is_nil(data) do
    Map.get(data, attribute)
  end

  defp get_from_existing_data(_, _), do: nil

  # Calculate age from birthdate using consistent logic with Ash calculation
  defp calculate_age_from_birthdate(nil), do: nil

  defp calculate_age_from_birthdate(birthdate) when is_struct(birthdate, Date) do
    today = Date.utc_today()

    case Date.compare(today, birthdate) do
      :gt ->
        years_diff = today.year - birthdate.year

        # Adjust if birthday hasn't occurred this year yet
        if {today.month, today.day} >= {birthdate.month, birthdate.day} do
          years_diff
        else
          years_diff - 1
        end

      _ ->
        # Future date or same date - treat as 0 age
        0
    end
  end

  defp calculate_age_from_birthdate(_), do: nil
end
