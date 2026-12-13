defmodule OneTopic.News.Article do
  use Ecto.Schema
  import Ecto.Changeset

  schema "articles" do
    field :title, :string
    field :url, :string
    field :summary, :string
    field :image_url, :string
    field :image_checked_at, :utc_datetime
    field :published_at, :utc_datetime
    field :fetched_at, :utc_datetime
    field :status, Ecto.Enum, values: [:new, :ignored, :used], default: :new

    belongs_to :source, OneTopic.News.Source

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(article, attrs) do
    article
    |> cast(attrs, [:title, :url, :summary, :image_url, :published_at, :fetched_at, :status])
    |> validate_required([:title, :url, :fetched_at])
    |> validate_format(:url, ~r/^https?:\/\//, message: "must start with http:// or https://")
    |> validate_format(:image_url, ~r/^https?:\/\//,
      message: "must start with http:// or https://"
    )
    |> unique_constraint(:url)
  end
end
