defmodule OneTopic.News.GlossaryTerm do
  use Ecto.Schema
  import Ecto.Changeset

  schema "glossary_terms" do
    field :term, :string
    field :definition, :string

    belongs_to :topic, OneTopic.News.Topic

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(term, attrs) do
    term
    |> cast(attrs, [:term, :definition])
    |> validate_required([:term, :definition])
    |> validate_length(:term, max: 80)
    |> validate_length(:definition, max: 500)
  end
end
