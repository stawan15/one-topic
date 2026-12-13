defmodule OneTopic.Repo.Migrations.AddAutoPublishToAiSettings do
  use Ecto.Migration

  def change do
    alter table(:ai_settings) do
      add :auto_publish, :boolean, default: true, null: false
    end
  end
end
