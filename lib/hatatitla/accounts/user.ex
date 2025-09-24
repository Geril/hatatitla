defmodule Hatatitla.Accounts.User do
  @moduledoc """
  Represents a user in the Hatatitla application, providing authentication and authorization capabilities.
  This resource is integrated with AshAuthentication for managing user authentication, password resets, and email confirmations.
  It includes actions for user registration, password management, and token generation.
  """

  alias Hatatitla.Shared.Enums

  # Password configuration
  @min_password_length 5
  @parent_email_age_requirement 13

  use Ash.Resource,
    otp_app: :hatatitla,
    domain: Hatatitla.Accounts,
    data_layer: AshPostgres.DataLayer,
    authorizers: [Ash.Policy.Authorizer],
    extensions: [AshGraphql.Resource, AshAuthentication]

  authentication do
    add_ons do
      log_out_everywhere do
        apply_on_password_change? true
      end

      confirmation :confirm_new_user do
        monitor_fields [:email]
        confirm_on_create? true
        confirm_on_update? false
        require_interaction? false
        confirmed_at_field :confirmed_at
        auto_confirm_actions [:reset_password_with_token]
        sender Hatatitla.Accounts.User.Senders.SendNewUserConfirmationEmail
      end
    end

    tokens do
      enabled? true
      token_resource Hatatitla.Accounts.Token
      signing_secret Hatatitla.Secrets
      store_all_tokens? true
      require_token_presence_for_authentication? true
      token_lifetime {30, :days}
    end

    strategies do
      password :password do
        identity_field :email
        hash_provider AshAuthentication.BcryptProvider
        sign_in_tokens_enabled? false

        resettable do
          sender Hatatitla.Accounts.User.Senders.SendPasswordResetEmail
          token_lifetime {5, :days}
          password_reset_action_name :reset_password_with_token
          request_password_reset_action_name :request_password_reset_token
        end
      end
    end
  end

  graphql do
    type :user

    queries do
      get :user_by_id, :by_id

      get :me, :get_by_subject do
        identity false
        hide_inputs [:subject]
      end

      get :user_login, :sign_in_with_password do
        identity false
        type_name :user_with_token
      end

      list :user_list, :list
    end

    mutations do
      create :user_create, :register_with_password

      update :user_verify, :confirm do
        identity false
      end

      update :user_password_reset, :reset_password_with_token do
        identity false
      end

      action :user_password_reset_link, :request_password_reset_token

      action :user_resend_verification_email, :resend_verification_email

      update :user_password_change, :change_password do
        identity false
      end

      update :user_update, :update

      destroy :user_delete, :destroy
    end
  end

  postgres do
    table "users"
    repo Hatatitla.Repo
  end

  actions do
    # Used by AshAuthentication internally for user verification and password resets
    defaults [:read, :destroy]

    # Our read action for getting a user by ID (we can't use the default read action because of policies)
    read :by_id do
      description "Get a user by ID"
      get? true
    end

    read :list do
      description "Get a list of users"
    end

    read :get_by_subject do
      description "Get a user by the subject claim in a JWT"
      argument :subject, :string, allow_nil?: true
      get? true
      prepare AshAuthentication.Preparations.FilterBySubject
    end

    update :change_password do
      # Use this action to allow users to change their password by providing
      # their current password and a new password.
      description "Change the user's password by providing the current password and a new password."
      require_atomic? false
      accept []
      argument :current_password, :string, sensitive?: true, allow_nil?: false
      argument :password, :string, sensitive?: true, allow_nil?: false, constraints: [min_length: @min_password_length]
      argument :password_confirmation, :string, sensitive?: true, allow_nil?: false

      validate confirm(:password, :password_confirmation)

      validate {AshAuthentication.Strategy.Password.PasswordValidation,
                strategy_name: :password, password_argument: :current_password}

      change {AshAuthentication.Strategy.Password.HashPasswordChange, strategy_name: :password}
    end

    update :update do
      description "Update user's base information (excluding sensitive fields)."
      require_atomic? false

      # Accept all user-editable attributes including role
      accept [
        :email,
        :verification_email,
        :first_name,
        :last_name,
        :birthdate,
        :role
      ]

      validate {Hatatitla.Accounts.User.Validations.ValidateEmail,
                parent_email_age_requirement: @parent_email_age_requirement}
    end

    read :sign_in_with_password do
      description "Attempt to sign in using a email and password."
      get? true

      argument :email, :ci_string do
        description "The email to use for retrieving the user."
        allow_nil? false
      end

      argument :password, :string do
        description "The password to check for the matching user."
        allow_nil? false
        sensitive? true
      end

      # validates the provided email and password and generates a token
      prepare AshAuthentication.Strategy.Password.SignInPreparation

      metadata :token, :string do
        description "A JWT that can be used to authenticate the user."
        allow_nil? false
      end
    end

    create :register_with_password do
      accept [:verification_email, :first_name, :last_name, :birthdate, :referrer]
      description "Register a new user with a email and password."

      argument :email, :ci_string do
        allow_nil? false
      end

      argument :password, :string do
        description "The proposed password for the user, in plain text."
        allow_nil? false
        constraints min_length: @min_password_length
        sensitive? true
      end

      argument :password_confirmation, :string do
        description "The proposed password for the user (again), in plain text."
        allow_nil? false
        sensitive? true
      end

      argument :space, Hatatitla.Accounts.User.Types.UserSpaceJoinInput do
        description "Space information for automatic joining after registration."
        allow_nil? true
      end

      # Sets the email from the argument
      change set_attribute(:email, arg(:email))

      # Hashes the provided password
      change AshAuthentication.Strategy.Password.HashPasswordChange

      # Generates an authentication token for the user
      change AshAuthentication.GenerateTokenChange

      # Automatically join the user to a space if space argument is provided
      change Hatatitla.Accounts.User.Changes.JoinSpaceAfterRegistration

      # validates that the password matches the confirmation
      validate AshAuthentication.Strategy.Password.PasswordConfirmationValidation

      validate {Hatatitla.Accounts.User.Validations.ValidateEmail,
                parent_email_age_requirement: @parent_email_age_requirement}

      metadata :token, :string do
        description "A JWT that can be used to authenticate the user."
        allow_nil? false
      end
    end

    action :request_password_reset_token do
      description "Send password reset instructions to a user if they exist."

      argument :email, :ci_string do
        allow_nil? false
      end

      # creates a reset token and invokes the relevant senders
      run {AshAuthentication.Strategy.Password.RequestPasswordReset, action: :get_by_email}
    end

    read :get_by_email do
      description "Looks up a user by their email"
      get? true

      argument :email, :ci_string do
        allow_nil? false
      end

      filter expr(email == ^arg(:email))
    end

    update :reset_password_with_token do
      description "Reset a user's password using a reset token that was previously generated."

      argument :reset_token, :string do
        allow_nil? false
        sensitive? true
      end

      argument :password, :string do
        description "The proposed password for the user, in plain text."
        allow_nil? false
        constraints min_length: @min_password_length
        sensitive? true
      end

      argument :password_confirmation, :string do
        description "The proposed password for the user (again), in plain text."
        allow_nil? false
        sensitive? true
      end

      # validates the provided reset token
      validate AshAuthentication.Strategy.Password.ResetTokenValidation

      # validates that the password matches the confirmation
      validate AshAuthentication.Strategy.Password.PasswordConfirmationValidation

      # Hashes the provided password
      change AshAuthentication.Strategy.Password.HashPasswordChange

      # Generates an authentication token for the user
      change AshAuthentication.GenerateTokenChange
    end

    action :resend_verification_email do
      description "Resend verification email to a user who hasn't confirmed yet."

      argument :email, :ci_string do
        allow_nil? false
      end

      run Hatatitla.Accounts.User.Actions.ResendVerificationEmail
    end
  end

  policies do
    bypass AshAuthentication.Checks.AshAuthenticationInteraction do
      authorize_if always()
    end

    bypass action(:register_with_password) do
      authorize_if always()
    end

    bypass action(:sign_in_with_password) do
      authorize_if always()
    end

    bypass action(:request_password_reset_token) do
      authorize_if always()
    end

    bypass action(:resend_verification_email) do
      authorize_if always()
    end

    bypass action(:get_by_subject) do
      authorize_if expr(id == ^actor(:id))
    end

    bypass action(:change_password) do
      authorize_if expr(id == ^actor(:id))
    end

    bypass action(:update) do
      # admins can do any update
      authorize_if actor_attribute_equals(:role, :admin)

      # but non-admins can't change roles
      forbid_if changing_attributes([:role])

      # users can update their own record
      authorize_if expr(id == ^actor(:id))

      # space admins can update user records of users in their spaces
      authorize_if {Hatatitla.Shared.Policy.SpaceMemberFilter, path: [:space_memberships, :space], roles: [:admin]}
    end

    bypass action(:reset_password_with_token) do
      authorize_if always()
    end

    bypass action(:read) do
      authorize_if always()
    end

    bypass action([:by_id, :list]) do
      description "Users can read their own user record and space admins/managers can read user records of users in their spaces"
      authorize_if expr(id == ^actor(:id))

      authorize_if {Hatatitla.Shared.Policy.SpaceMemberFilter,
                    path: [:space_memberships, :space], roles: [:admin, :manager]}
    end

    bypass action(:destroy) do
      description "Only admins or users themselves are permitted to delete user accounts."
      authorize_if actor_attribute_equals(:role, :admin)
      authorize_if expr(id == ^actor(:id))
    end

    policy always() do
      forbid_if always()
    end
  end

  attributes do
    uuid_primary_key :id

    attribute :email, :ci_string do
      allow_nil? false
      public? true
    end

    attribute :verification_email, :ci_string do
      allow_nil? false
      public? true
    end

    attribute :hashed_password, :string do
      allow_nil? true
      sensitive? true
    end

    attribute :confirmed_at, :utc_datetime_usec

    attribute :first_name, :string do
      public? true
      allow_nil? false
      description "The user's first name."
    end

    attribute :last_name, :string do
      public? true
      allow_nil? false
      description "The user's last name."
    end

    attribute :birthdate, :date do
      public? true
      allow_nil? true
      description "The user's birthdate."
    end

    attribute :referrer, :string do
      public? true
      allow_nil? true
      description "The referrer (source) of the user."
    end

    attribute :role, Enums.UserRole do
      default :user
      allow_nil? false
      public? true
      description "Defines the system role of the user."
    end

    timestamps()
  end

  relationships do
    has_many :space_memberships, Hatatitla.Spaces.SpaceMembership do
      public? true
    end

    many_to_many :spaces, Hatatitla.Spaces.Space do
      through Hatatitla.Spaces.SpaceMembership
      public? true
    end
  end

  calculations do
    calculate :age, :integer, expr(fragment("date_part('year', age(?))", birthdate)) do
      description "The user's age in years, calculated from their birthdate (if provided)."
      public? true
      allow_nil? true
    end
  end

  identities do
    identity :unique_email, [:email]
  end
end
