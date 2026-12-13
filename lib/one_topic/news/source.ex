defmodule OneTopic.News.Source do
  use Ecto.Schema
  import Ecto.Changeset

  schema "sources" do
    field :name, :string
    field :feed_url, :string
    field :category, :string
    field :locale, :string, default: "en"
    field :active, :boolean, default: true
    field :last_fetched_at, :utc_datetime

    has_many :articles, OneTopic.News.Article

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(source, attrs) do
    source
    |> cast(attrs, [:name, :feed_url, :category, :locale, :active])
    |> validate_required([:name, :feed_url, :category])
    |> validate_format(:feed_url, ~r/^https?:\/\//,
      message: "must start with http:// or https://"
    )
    |> validate_inclusion(:locale, OneTopic.News.Topic.locales())
    |> unique_constraint(:feed_url)
  end

  def touch_changeset(source) do
    change(source, last_fetched_at: DateTime.utc_now() |> DateTime.truncate(:second))
  end
end
