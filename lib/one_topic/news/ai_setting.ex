defmodule OneTopic.News.AISetting do
  use Ecto.Schema
  import Ecto.Changeset

  @default_base_url "https://opencode.ai/inference/go/openai/v1"
  @default_model "deepseek-v4.1-flash"

  @preset_models [
    {"deepseek-v4.1-flash", "DeepSeek V4.1 Flash (fast, recommended)"},
    {"deepseek-v4-pro", "DeepSeek V4 Pro"},
    {"glm-5.3", "GLM-5.3"},
    {"minimax-m4", "MiniMax M4"}
  ]

  schema "ai_settings" do
    field :key, :string, default: "default"
    field :api_key, :string
    field :base_url, :string, default: @default_base_url
    field :model, :string, default: @default_model
    field :auto_publish, :boolean, default: true
    field :clear_api_key, :boolean, virtual: true, default: false

    timestamps(type: :utc_datetime)
  end

  def default_base_url, do: @default_base_url
  def default_model, do: @default_model
  def preset_models, do: @preset_models

  @doc false
  def changeset(setting, attrs) do
    setting
    |> cast(attrs, [:api_key, :base_url, :model, :auto_publish, :clear_api_key])
    |> normalize_fields()
    |> validate_required([:base_url, :model])
    |> validate_format(:base_url, ~r/^https?:\/\//,
      message: "must start with http:// or https://"
    )
    |> validate_length(:base_url, max: 300)
    |> validate_length(:model, max: 120)
    |> validate_length(:api_key, max: 500)
    |> unique_constraint(:key)
  end

  def masked_api_key(%__MODULE__{api_key: key}), do: masked_api_key(key)
  def masked_api_key(nil), do: nil
  def masked_api_key(""), do: nil

  def masked_api_key(key) when is_binary(key) do
    len = String.length(key)

    cond do
      len <= 6 -> "••••"
      len <= 10 -> String.slice(key, 0, 2) <> "••••" <> String.slice(key, -2, 2)
      true -> String.slice(key, 0, 4) <> "••••" <> String.slice(key, -4, 4)
    end
  end

  defp normalize_fields(changeset) do
    changeset =
      changeset
      |> trim_field(:base_url)
      |> trim_field(:model)

    clear? = get_field(changeset, :clear_api_key) == true

    case Map.fetch(changeset.changes, :api_key) do
      _ when clear? ->
        put_change(changeset, :api_key, nil)

      :error ->
        changeset

      {:ok, nil} ->
        # Leave existing saved key intact when the password field is submitted blank.
        delete_change(changeset, :api_key)

      {:ok, raw} ->
        trimmed = String.trim(to_string(raw))

        if trimmed == "" do
          delete_change(changeset, :api_key)
        else
          put_change(changeset, :api_key, trimmed)
        end
    end
  end

  defp trim_field(changeset, field) do
    case get_change(changeset, field) do
      val when is_binary(val) -> put_change(changeset, field, String.trim(val))
      _ -> changeset
    end
  end
end
