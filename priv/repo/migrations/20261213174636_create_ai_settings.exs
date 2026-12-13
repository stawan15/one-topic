defmodule OneTopic.Repo.Migrations.CreateAiSettings do
  use Ecto.Migration

  def change do
    create table(:ai_settings) do
      add :key, :string, null: false, default: "default"
      add :api_key, :string
      add :base_url, :string, null: false
      add :model, :string, null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:ai_settings, [:key])
  end
end
