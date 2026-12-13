defmodule OneTopic.Repo.Migrations.CreateArticles do
  use Ecto.Migration

  def change do
    create table(:articles) do
      add :title, :string, null: false
      add :url, :string, null: false
      add :summary, :text
      add :published_at, :utc_datetime
      add :fetched_at, :utc_datetime, null: false
      add :status, :string, null: false, default: "new"
      add :source_id, references(:sources, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:articles, [:url])
    create index(:articles, [:status, :fetched_at])
    create index(:articles, [:source_id])
  end
end
