defmodule OneTopic.Repo.Migrations.AddLocaleToTopicsSourcesAndSubscribers do
  use Ecto.Migration

  def change do
    alter table(:topics) do
      add :locale, :string, null: false, default: "en"
    end

    alter table(:sources) do
      add :locale, :string, null: false, default: "en"
    end

    alter table(:subscribers) do
      add :locale, :string, null: false, default: "en"
    end

    create index(:topics, [:locale, :status, :published_on])
    create index(:sources, [:locale, :active])
    create index(:subscribers, [:locale, :confirmed_at])
  end
end
