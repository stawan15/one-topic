defmodule OneTopic.News.Subscriber do
  use Ecto.Schema
  import Ecto.Changeset

  @email_regex ~r/^[^\s@]+@[^\s@]+\.[^\s@]+$/

  schema "subscribers" do
    field :email, :string
    field :locale, :string, default: "en"
    field :confirmed_at, :utc_datetime
    field :confirmation_token, :string
    field :unsubscribe_token, :string

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(subscriber, attrs) do
    subscriber
    |> cast(attrs, [:email, :locale])
    |> update_change(:email, &normalize_email/1)
    |> validate_required([:email])
    |> validate_format(:email, @email_regex)
    |> validate_inclusion(:locale, OneTopic.News.Topic.locales())
    |> unique_constraint(:email)
  end

  def confirmed?(%__MODULE__{confirmed_at: nil}), do: false
  def confirmed?(%__MODULE__{}), do: true

  defp normalize_email(email) when is_binary(email) do
    email
    |> String.trim()
    |> String.downcase()
  end

  defp normalize_email(email), do: email
end
