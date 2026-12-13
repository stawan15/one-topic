defmodule OneTopic.News.Topic do
  use Ecto.Schema
  import Ecto.Changeset

  @categories ~w(World Politics Technology Cyber Science Business Health Sports Culture About)
  @levels ~w(A2 B1 B2)
  @locales ~w(en th)

  schema "topics" do
    field :title, :string
    field :slug, :string
    field :summary, :string
    field :bullets, {:array, :string}, default: []
    field :bullets_text, :string, virtual: true
    field :why_matters, :string
    field :glossary_text, :string, virtual: true
    field :category, :string
    field :level, :string, default: "B1"
    field :read_seconds, :integer, default: 90
    field :source_name, :string
    field :source_url, :string
    field :published_on, :date
    field :locale, :string, default: "en"
    field :status, Ecto.Enum, values: [:draft, :published], default: :draft

    has_many :glossary_terms, OneTopic.News.GlossaryTerm, on_delete: :delete_all

    timestamps(type: :utc_datetime)
  end

  def categories, do: @categories
  def levels, do: @levels
  def locales, do: @locales

  @doc false
  def changeset(topic, attrs) do
    topic
    |> cast(attrs, [
      :title,
      :slug,
      :summary,
      :bullets,
      :bullets_text,
      :why_matters,
      :glossary_text,
      :category,
      :level,
      :read_seconds,
      :source_name,
      :source_url,
      :published_on,
      :locale,
      :status
    ])
    |> put_bullets_from_text()
    |> put_slug()
    |> validate_required([:title, :slug, :summary, :why_matters, :category, :published_on])
    |> validate_length(:title, max: 140)
    |> validate_length(:summary, max: 500)
    |> validate_bullets()
    |> validate_length(:why_matters, max: 3000)
    |> validate_inclusion(:category, @categories)
    |> validate_inclusion(:level, @levels)
    |> validate_inclusion(:locale, @locales)
    |> validate_number(:read_seconds, greater_than: 0, less_than: 3600)
    |> validate_format(:source_url, ~r/^https?:\/\//,
      message: "must start with http:// or https://"
    )
    |> unique_constraint(:slug)
  end

  defp put_bullets_from_text(changeset) do
    case get_change(changeset, :bullets_text) do
      nil -> changeset
      text -> put_change(changeset, :bullets, split_lines(text))
    end
  end

  defp validate_bullets(changeset) do
    case length(get_field(changeset, :bullets) || []) do
      0 -> add_error(changeset, :bullets, "should have at least 1 item")
      count when count > 5 -> add_error(changeset, :bullets, "should have at most 5 items")
      _ -> changeset
    end
  end

  defp put_slug(changeset) do
    slug = get_field(changeset, :slug)

    if is_nil(slug) or String.trim(slug) == "" do
      base = slugify(get_field(changeset, :title) || "")

      if base == "" do
        changeset
      else
        date = get_field(changeset, :published_on)
        put_change(changeset, :slug, if(date, do: "#{date}-#{base}", else: base))
      end
    else
      put_change(changeset, :slug, slugify(slug))
    end
  end

  defp slugify(value) do
    value
    |> to_string()
    |> String.downcase()
    |> String.replace(~r/[^\p{L}\p{M}\p{N}]+/u, "-")
    |> String.trim("-")
  end

  defp split_lines(text) do
    text
    |> to_string()
    |> String.split(~r/\r?\n/)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
  end
end
