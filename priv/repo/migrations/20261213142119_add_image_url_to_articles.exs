defmodule OneTopic.Repo.Migrations.AddImageUrlToArticles do
  use Ecto.Migration

  def change do
    alter table(:articles) do
      add :image_url, :text
    end
  end
end
