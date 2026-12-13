defmodule OneTopic.Repo.Migrations.CreateTopics do
  use Ecto.Migration

  def change do
    create table(:topics) do
      add :title, :string, null: false
      add :slug, :string, null: false
      add :summary, :text, null: false
      add :bullets, {:array, :string}, null: false, default: []
      add :why_matters, :text, null: false
      add :category, :string, null: false
      add :level, :string, null: false, default: "B1"
      add :read_seconds, :integer, null: false, default: 90
      add :source_name, :string
      add :source_url, :string
      add :published_on, :date, null: false
      add :status, :string, null: false, default: "draft"

      timestamps(type: :utc_datetime)
    end

    create unique_index(:topics, [:slug])
    create index(:topics, [:published_on])
    create index(:topics, [:status, :published_on])
  end
end
