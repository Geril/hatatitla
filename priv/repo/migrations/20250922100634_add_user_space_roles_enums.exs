defmodule Hatatitla.Repo.Migrations.AddUserSpaceRolesEnums do
  @moduledoc """
  Migration to create the PostgreSQL enum type for user roles and space roles.
  """

  use Ecto.Migration
  alias Hatatitla.Shared.Enums
  @disable_ddl_transaction true

  def up do
    AshPostgres.Migration.create_enum(Enums.UserRole)
    AshPostgres.Migration.create_enum(Enums.SpaceRole)
  end

  def down do
    AshPostgres.Migration.drop_enum(Enums.UserRole)
    AshPostgres.Migration.drop_enum(Enums.SpaceRole)
  end
end
