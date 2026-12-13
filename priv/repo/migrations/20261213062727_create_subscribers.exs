defmodule OneTopic.Repo.Migrations.CreateSubscribers do
  use Ecto.Migration

  def change do
    create table(:subscribers) do
      add :email, :string, null: false
      add :confirmed_at, :utc_datetime
      add :confirmation_token, :string, null: false
      add :unsubscribe_token, :string, null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:subscribers, [:email])
    create unique_index(:subscribers, [:confirmation_token])
    create unique_index(:subscribers, [:unsubscribe_token])
  end
end
