defmodule Hatatitla.Shared.Changes.GenerateSlug do
  @moduledoc """
  Ash resource change for automatic slug generation from source attributes.

  This change module provides automatic slug generation functionality for Ash resources.
  It generates URL-friendly slugs from specified source attributes when the slug field
  is not explicitly provided, ensuring consistent and predictable slug creation across
  your application.

  ## Behavior

  The change operates with the following logic:

  1. **Existing slug preservation** - If a slug is already provided and non-empty, it remains unchanged
  2. **Conditional generation** - Slugs are only generated when the slug field is nil or empty
  3. **Source field validation** - Generation only occurs if the source field contains a non-empty string
  4. **Database-level uniqueness** - Relies on database constraints and identity validations for uniqueness enforcement

  ## Configuration

  ### Options

  - `:from` - The source attribute to generate the slug from (default: `:name`)
  - `:field` - The target slug field name (default: `:slug`)

  ### Usage in Resources

  **Note**: This change module requires manual action argument setup. For automatic setup,
  use the `slug_change/1` macro from `Hatatitla.Shared.Actions` instead.

  #### Manual Setup (using this change directly)

      actions do
        create :create do
          accept [:name, :slug]

          # Required: Make slug optional while keeping DB constraint
          argument :slug, :string do
            allow_nil? true
          end

          change {Hatatitla.Shared.Changes.GenerateSlug, from: :name}
        end

        update :update do
          accept [:title, :url_slug]

          # Required: Make custom slug field optional
          argument :url_slug, :string do
            allow_nil? true
          end

          change {Hatatitla.Shared.Changes.GenerateSlug, from: :title, field: :url_slug}
        end
      end

  #### Recommended: Use the `slug_change/1` macro instead

  The `slug_change/1` macro from `Hatatitla.Shared.Actions` automatically handles
  the argument setup:

      import Hatatitla.Shared.Actions

      actions do
        create :create do
          accept [:name, :slug]
          slug_change(from: :name)  # Automatically adds argument setup
        end
      end

  ## Requirements

  ### Resource Setup

  1. **Slug attribute** - The resource must have the target slug attribute defined (default: `:slug`)
  2. **Source attribute** - The specified source attribute (e.g., `:name`) must exist
  3. **Identity constraints** - Uniqueness should be enforced via database constraints:

         identities do
           identity :unique_slug, [:slug]
           # Or for custom slug field:
           identity :unique_url_slug, [:url_slug]
         end

  ## Error Handling

  - **Empty source fields** - Returns changeset unchanged; validation layers handle required field enforcement
  - **Duplicate slugs** - Database constraints return appropriate validation errors
  - **Invalid input types** - Non-string source values are ignored gracefully

  ## Examples

      # Generate slug from name field to :slug attribute
      change {Hatatitla.Shared.Changes.GenerateSlug, from: :name}

      # Generate slug from title field to :slug attribute
      change {Hatatitla.Shared.Changes.GenerateSlug, from: :title}

      # Generate from :name to custom slug field
      change {Hatatitla.Shared.Changes.GenerateSlug, from: :name, field: :url_slug}

      # Use default source field (:name) and target field (:slug)
      change Hatatitla.Shared.Changes.GenerateSlug
  """

  use Ash.Resource.Change

  @impl true
  def change(changeset, opts, _context) do
    source_field = Keyword.get(opts, :from, :name)
    slug_field = Keyword.get(opts, :field, :slug)

    case Ash.Changeset.get_attribute(changeset, slug_field) do
      slug when is_binary(slug) and slug != "" ->
        # Slug already provided, don't change it
        changeset

      _ ->
        # No slug provided, generate from source field
        case Ash.Changeset.get_attribute(changeset, source_field) do
          source_value when is_binary(source_value) and source_value != "" ->
            generated_slug = Slug.slugify(source_value)
            Ash.Changeset.change_attribute(changeset, slug_field, generated_slug)

          _ ->
            # No source value provided, validation will catch this if required
            changeset
        end
    end
  end
end
