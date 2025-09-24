defmodule Hatatitla.Spaces do
  @moduledoc false

  use Ash.Domain,
    otp_app: :hatatitla,
    extensions: [AshGraphql.Domain, Ash.Policy.Authorizer]

  graphql do
    root_level_errors? true
  end

  resources do
    resource Hatatitla.Spaces.Space do
      define :join_space, action: :join, args: [:id, :user_id, :code]
    end

    resource Hatatitla.Spaces.SpaceMembership
  end

  policies do
    # Global admins can do everything
    # add a bypass up front to allow administrators to do whatever they want
    bypass actor_attribute_equals(:role, "admin") do
      authorize_if always()
    end
  end
end
