defmodule Hatatitla.Shared.Actions do
  @moduledoc """
  Shared action utilities and change macros for Hatatitla resources.

  This module provides reusable macros for common action patterns, focusing on
  action-level behaviors such as automatic field generation and data transformations.

  ## Usage

      import Hatatitla.Shared.Actions

  ## Available Macros

  - `slug_change/1` - Configures automatic slug generation from source attributes

  ## Example

      defmodule MyApp.Post do
        use Ash.Resource
        import Hatatitla.Shared.Attributes
        import Hatatitla.Shared.Actions

        attributes do
          name_and_slug()
        end

        actions do
          create :create do
            accept [:name, :slug]
            slug_change(from: :name)  # Automatically makes slug optional in the action
          end
        end

        identities do
          identity :unique_slug, [:slug]
        end
      end
  """

  @doc """
  Adds automatic slug generation change to action definitions with optional argument input.

  This macro provides a convenient way to set up slug generation that automatically:
  1. Makes the slug field optional in argument input
  2. Configures the generation change from a source field
  3. Preserves database NOT NULL constraints

  ## Benefits over using `Hatatitla.Shared.Changes.GenerateSlug` directly

  - **Automatic argument setup**: No need to manually add `argument :slug`
  - **Consistent pattern**: Ensures the same setup across all resources
  - **Less boilerplate**: Single macro call vs multiple configuration steps
  - **Future-proof**: Updates to the pattern only need to be made in one place

  ## Options

  - `:from` - The source attribute to generate the slug from (default: `:name`)
  - `:field` - The slug field name (default: `:slug`)

  ## Examples

      # Basic usage - generates slug from :name, makes :slug optional
      create :create do
        accept [:name, :slug]
        slug_change(from: :name)
      end

      # Custom source field
      update :update do
        accept [:title, :slug]
        slug_change(from: :title)
      end

      # Custom slug field name
      create :create do
        accept [:name, :url_slug]
        slug_change(from: :name, field: :url_slug)
      end

  ## What this macro generates

      slug_change(from: :name)

      # Expands to:
      argument :slug, :string do
        allow_nil? true
      end

      change {Hatatitla.Shared.Changes.GenerateSlug, from: :name}

  ## Manual setup (if not using this macro)

  If you prefer to use `Hatatitla.Shared.Changes.GenerateSlug` directly:

      actions do
        create :create do
          accept [:name, :slug]

          # You must manually add this for GraphQL optional input
          argument :slug, :string do
            allow_nil? true
          end

          change {Hatatitla.Shared.Changes.GenerateSlug, from: :name}
        end
      end

  ## Requirements

  - Slug and source attributes must exist in the resource
  - Add uniqueness constraint: `identity :unique_slug, [:slug]`
  - Include both fields in action's `accept` list

  ## GraphQL Result

      input SpaceCreateInput {
        name: String!    # Required
        slug: String     # Optional - auto-generated if not provided
      }
  """
  defmacro slug_change(opts \\ []) do
    from_field = Keyword.get(opts, :from, :name)
    slug_field = Keyword.get(opts, :field, :slug)

    quote do
      # Add slug as optional argument
      argument unquote(slug_field), :string do
        allow_nil? true
      end

      change {Hatatitla.Shared.Changes.GenerateSlug, from: unquote(from_field), field: unquote(slug_field)}
    end
  end
end
