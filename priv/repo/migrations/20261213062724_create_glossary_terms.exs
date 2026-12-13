defmodule OneTopic.Repo.Migrations.CreateGlossaryTerms do
  use Ecto.Migration

  def change do
    create table(:glossary_terms) do
      add :term, :string, null: false
      add :definition, :text, null: false
      add :topic_id, references(:topics, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create index(:glossary_terms, [:topic_id])
  end
end
