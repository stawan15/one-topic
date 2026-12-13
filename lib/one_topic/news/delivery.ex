defmodule OneTopic.News.Delivery do
  use Ecto.Schema
  import Ecto.Changeset

  schema "deliveries" do
    field :sent_at, :utc_datetime

    belongs_to :subscriber, OneTopic.News.Subscriber
    belongs_to :topic, OneTopic.News.Topic

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(delivery, attrs) do
    delivery
    |> cast(attrs, [:sent_at])
    |> validate_required([:sent_at])
    |> unique_constraint([:subscriber_id, :topic_id])
  end
end
