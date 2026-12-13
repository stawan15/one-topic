defmodule OneTopic.Repo.Migrations.CreateSources do
  use Ecto.Migration

  def change do
    create table(:sources) do
      add :name, :string, null: false
      add :feed_url, :string, null: false
      add :category, :string, null: false
      add :active, :boolean, null: false, default: true
      add :last_fetched_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create unique_index(:sources, [:feed_url])
  end
end
