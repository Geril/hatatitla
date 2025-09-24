defmodule Hatatitla.Shared.Attributes do
  @moduledoc """
  Shared attribute definitions for Hatatitla resources.

  This module provides reusable macros for common attribute patterns used across
  Ash resources, including standardized name and slug attributes.

  ## Usage

  Import this module in your Ash resources to access the attribute macros:

      import Hatatitla.Shared.Attributes

  For action-related macros (like slug generation), also import:

      import Hatatitla.Shared.Actions

  ## Available Macros

  - `name/1` - Adds a standard name attribute
  - `slug/1` - Adds a slug attribute with validation rules
  - `name_and_slug/2` - Convenient combination of name and slug attributes
  - `rich_text/1` - Adds a rich text attribute for storing Tiptap editor content
  - `desc_rich/0` - Convenient alias for `rich_text(field_name: :desc)`

  ## Slug Generation

  **Important**: Slug generation is NOT automatic. You must explicitly configure it in your actions.
  **Important**: Uniqueness constraints for slugs must be defined at the resource level.

  To enable slug generation, you have two options:

  ### Option 1: Using the `slug_change/1` macro from `Hatatitla.Shared.Actions` (recommended)
  ```elixir
  import Hatatitla.Shared.Actions

  actions do
    create :create do
      accept [:name, :slug]
      slug_change(from: :name)  # Automatically makes slug optional in the action
    end
  end
  ```

  ### Option 2: Using the change module directly (requires manual argument setup)
  ```elixir
  actions do
    create :create do
      accept [:name, :slug]

      # Required: Make slug optional in arguments while keeping DB constraint
      argument :slug, :string do
        allow_nil? true
      end

      change {Hatatitla.Shared.Changes.GenerateSlug, from: :name}
    end
  end
  ```  You must also define **uniqueness constraints** at the resource level:
  ```elixir
  identities do
    identity :unique_slug, [:slug]
  end
  ```
  """

  @doc """
  Adds a standard name attribute with configurable options.

  This macro creates a string attribute named `:name` with sensible defaults
  for most use cases. The name is typically displayed in user interfaces
  and most of the time used as the source for slug generation.

  ## Options

  - `:description` - Custom description for the attribute (default: "The name displayed in the UI")
  - `:allow_nil?` - Whether to allow nil values (default: false)
  - `:public?` - Whether the attribute is publicly accessible (default: true)
  - `:max_length` - Maximum character length (default: 255)

  ## Examples

      # Basic usage with defaults
      name()

      # Custom description and length
      name(description: "Article title", max_length: 100)

      # Allow nil values
      name(allow_nil?: true)
  """
  defmacro name(opts \\ []) do
    description = Keyword.get(opts, :description, "The name displayed in the UI")
    allow_nil = Keyword.get(opts, :allow_nil?, false)
    public = Keyword.get(opts, :public?, true)
    max_length = Keyword.get(opts, :max_length, 255)

    quote do
      attribute :name, :string do
        description unquote(description)
        allow_nil? unquote(allow_nil)
        public? unquote(public)
        constraints max_length: unquote(max_length)
      end
    end
  end

  @doc """
  Adds a slug attribute with validation rules.

  **IMPORTANT**: Uniqueness constraints for slugs must be defined at the resource level.

  **IMPORTANT**: This macro only creates the attribute. Slug generation is NOT automatic.
  You must explicitly configure generation in your actions using either:
  - `slug_change(from: :field)` macro from `Hatatitla.Shared.Actions`, or
  - `change {Hatatitla.Shared.Changes.GenerateSlug, from: :field}` directly

  Creates a string attribute named `:slug` that follows URL-friendly formatting
  rules. Slugs are commonly used in URLs and must contain only alphanumeric
  characters, hyphens, and underscores.

  ## Options

  - `:from` - Updates the description to indicate which field slug can be generated from
  - `:description` - Custom description for the attribute
  - `:max_length` - Maximum character length (default: 255)
  - `:allow_nil?` - Whether to allow nil values (default: false)
  - `:public?` - Whether the attribute is publicly accessible (default: true)

  ## Examples

      # Basic slug (no generation)
      slug()

      # Slug with generation hint in description
      slug(from: :name)

      # Custom description and length
      slug(description: "SEO-friendly URL segment", max_length: 100)

  ## Generation Setup (Choose One Method)

      # Method 1: Using slug_change macro from Hatatitla.Shared.Actions (recommended)
      import Hatatitla.Shared.Actions

      attributes do
        slug(from: :name)
      end

      actions do
        create :create do
          accept [:name, :slug]
          slug_change(from: :name)  # Automatically makes slug optional in the action
        end
      end

      # Method 2: Using change module directly (requires manual setup)
      actions do
        create :create do
          accept [:name, :slug]

          # Required: Make slug optional in arguments while keeping DB constraint
          argument :slug, :string do
            allow_nil? true
          end

          change {Hatatitla.Shared.Changes.GenerateSlug, from: :name}
        end
      end      # Required: Uniqueness constraint
      identities do
        identity :unique_slug, [:slug]
      end
  """
  defmacro slug(opts \\ []) do
    max_length = Keyword.get(opts, :max_length, 255)
    from_field = Keyword.get(opts, :from)

    # Build description based on whether from_field is provided
    base_description = Keyword.get(opts, :description, "A URL-friendly identifier mostly used in links")

    description =
      case from_field do
        nil ->
          base_description

        field ->
          base_description <>
            " (if not provided, it will be generated from #{field} field at the creation of the resource)"
      end

    # Slug should always be non-nullable
    allow_nil = Keyword.get(opts, :allow_nil?, false)

    public = Keyword.get(opts, :public?, true)

    quote do
      attribute :slug, :string do
        description unquote(description)
        allow_nil? unquote(allow_nil)
        public? unquote(public)
        constraints match: ~r/^[a-zA-Z0-9_-]+$/, max_length: unquote(max_length)
      end
    end
  end

  defmacro name_and_slug(name_opts \\ [], slug_opts \\ [])

  @doc """
  Adds both name and slug attributes.

  **IMPORTANT**: This macro only creates the attributes. Slug generation nor uniqueness is NOT automatic.
  You must explicitly configure generation in your actions.

  This convenience macro combines the `name/1` and `slug/1` macros to create
  a common pattern where a resource has both a display name and a URL-friendly
  slug that can be generated from the name.

  ## Required Setup for Generation

  Choose one of these methods to enable slug generation:

  ### Method 1: Using slug_change macro from `Hatatitla.Shared.Actions` (recommended)

  ```elixir
  import Hatatitla.Shared.Actions

  actions do
    create :create do
      accept [:name, :slug]
      slug_change(from: :name)  # Automatically makes slug optional in the action
    end
  end
  ```

  ### Method 2: Using change module directly (requires manual argument setup)
  ```elixir
  actions do
    create :create do
      accept [:name, :slug]

      # Required: Make slug optional in arguments while keeping DB constraint
      argument :slug, :string do
        allow_nil? true
      end

      change {Hatatitla.Shared.Changes.GenerateSlug, from: :name}
    end
  end
  ```  ### Required: Add uniqueness constraint
  ```elixir
  identities do
    identity :unique_slug, [:slug]
  end
  ```

  ## Options

  - `:name_options` - Keyword list passed to `name/1` macro
  - `:slug_options` - Keyword list passed to `slug/1` macro (`:from` is automatically set to `:name`)

  ## Examples

      # Basic usage (no generation configured)
      name_and_slug()

      # Custom options for both attributes
      name_and_slug(
        [description: "Post title", max_length: 100],
        [description: "URL slug for the post", max_length: 50]
      )

  ## Complete Resource Example

      defmodule MyApp.Post do
        use Ash.Resource
        import Hatatitla.Shared.Attributes
        import Hatatitla.Shared.Actions

        attributes do
          uuid_primary_key :id
          name_and_slug()
          timestamps()
        end

        actions do
          create :create do
            accept [:name, :slug]
            # Choose one of these methods:
            slug_change(from: :name)
            # OR: change {Hatatitla.Shared.Changes.GenerateSlug, from: :name}
          end

          update :update do
            accept [:name, :slug]
            slug_change(from: :name)
          end
        end

        identities do
          identity :unique_slug, [:slug]
        end
      end
  """
  defmacro name_and_slug(name_opts, slug_opts) do
    quote do
      name(unquote(name_opts))
      slug(unquote([from: :name] ++ slug_opts))
    end
  end

  @doc """
  Adds a rich text attribute for storing structured content from Tiptap editor.

  Creates a `:map` attribute that stores Tiptap editor content as JSON, preserving
  the document structure, formatting, and metadata. This format is ideal for
  rich text editors like Tiptap that work natively with JSON document structures.

  ## Options

  - `:field_name` - Name of the attribute (default: `:desc`)
  - `:desc` - Custom description for the attribute
  - `:allow_nil?` - Whether to allow nil values (default: true)
  - `:public?` - Whether the attribute is publicly accessible (default: true)

  ## Examples

      # Basic usage with default field name (:desc)
      rich_text()

      # Custom field name
      rich_text(field_name: :content)

      # Custom description and required field
      rich_text(
        field_name: :bio,
        description: "User biography in rich text format",
        allow_nil?: false
      )

  ## JSON Structure

  The stored JSON follows Tiptap's document structure:

      %{
        "type" => "doc",
        "content" => [
          %{
            "type" => "paragraph",
            "content" => [
              %{"type" => "text", "text" => "Regular text with "},
              %{"type" => "text", "text" => "bold formatting", "marks" => [%{"type" => "bold"}]}
            ]
          },
          %{
            "type" => "heading",
            "attrs" => %{"level" => 2},
            "content" => [%{"type" => "text", "text" => "Heading 2"}]
          }
        ]
      }

  ## Frontend Integration

      // Tiptap gives you JSON directly
      const content = editor.getJSON()

      // Send to API (GraphQL mutation)
      mutation CreatePost($input: PostCreateInput!) {
        postCreate(input: { desc: content }) {
          result { id, desc }
        }
      }

      // Load from API back to editor
      editor.commands.setContent(post.desc)

  ## Database Storage

  - **PostgreSQL**: Stored as `JSONB` for efficient querying and indexing
  - **Validation**: JSON structure is preserved and validated by the database
  - **Querying**: Can query specific parts of the document using PostgreSQL JSON operators
  """
  defmacro rich_text(opts \\ []) do
    field_name = Keyword.get(opts, :field_name, :desc)
    description = Keyword.get(opts, :description, "Rich text content stored as structured JSON")
    allow_nil = Keyword.get(opts, :allow_nil?, true)
    public = Keyword.get(opts, :public?, true)

    quote do
      attribute unquote(field_name), :map do
        description unquote(description)
        allow_nil? unquote(allow_nil)
        public? unquote(public)
      end
    end
  end

  @doc """
  Convenient alias for creating a rich text description field.

  This is equivalent to calling:
  ```elixir
    rich_text(field_name: :desc, description: "Description stored as structured JSON")
  ```
  and creates a `:desc` attribute optimized for storing Tiptap editor content.

  ## Example

      # Simple usage - creates :desc field
      desc_rich()

  ## Equivalent to

      rich_text(field_name: :desc, description: "Description stored as structured JSON")

  For more customization options, use `rich_text/1` directly.
  """
  defmacro desc_rich do
    quote do
      rich_text(field_name: :desc, description: "Description stored as structured JSON")
    end
  end
end
