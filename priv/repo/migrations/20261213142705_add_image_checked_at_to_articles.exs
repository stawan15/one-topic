defmodule OneTopic.Repo.Migrations.AddImageCheckedAtToArticles do
  use Ecto.Migration

  def change do
    alter table(:articles) do
      add :image_checked_at, :utc_datetime
    end
  end
end
