defmodule Mix.Tasks.OneTopic.GenerateBrief do
  use Mix.Task

  @shortdoc "Generates a daily 90-second brief using OpenCode Go (deepseek-v4.1-flash)"

  @moduledoc """
  Generates daily 90-second brief(s) from recently fetched RSS articles using
  OpenCode Go (`deepseek-v4.1-flash`).

      mix one_topic.generate_brief
      mix one_topic.generate_brief --publish
      mix one_topic.generate_brief --locale th --publish
      mix one_topic.generate_brief --article-id 42 --locale th

  Options:
    * `--locale` — `th` or `en` (defaults to generating both `th` and `en`)
    * `--publish` — publish immediately instead of saving as draft
    * `--article-id` — draft from a specific fetched article ID
    * `--model` — override model ID (defaults to `OPENCODE_MODEL` or `deepseek-v4.1-flash`)

  Requires `OPENCODE_API_KEY` (or `OPENCODE_GO_API_KEY`) in the environment.
  """

  alias OneTopic.News
  alias OneTopic.News.BriefGenerator

  @impl Mix.Task
  def run(args) do
    Mix.Task.run("app.start")

    {parsed, _rest, _invalid} =
      OptionParser.parse(args,
        strict: [locale: :string, publish: :boolean, article_id: :integer, model: :string]
      )

    opts =
      []
      |> maybe_put(:publish, parsed[:publish])
      |> maybe_put(:model, parsed[:model])

    unless BriefGenerator.configured?(opts) do
      Mix.raise(
        "OPENCODE_API_KEY is not set. Export OPENCODE_API_KEY (your OpenCode Go key) and retry."
      )
    end

    IO.puts("Using OpenCode Go model: #{BriefGenerator.model(opts)}")

    case parsed[:article_id] do
      nil ->
        locales = if parsed[:locale], do: [parsed[:locale]], else: ~w(th en)
        result = BriefGenerator.generate_daily(Keyword.put(opts, :locales, locales))

        Enum.each(result.created, fn {locale, topic} ->
          IO.puts("[#{locale}] #{topic.status}: #{topic.title} (/topics/#{topic.slug})")
        end)

        Enum.each(result.errors, fn {locale, reason} ->
          IO.puts("[#{locale}] ERROR: #{format_error(reason)}")
        end)

      article_id ->
        article = News.get_article!(article_id)
        article_opts = maybe_put(opts, :locale, parsed[:locale])

        case BriefGenerator.create_from_article(article, article_opts) do
          {:ok, topic} ->
            IO.puts("[#{topic.locale}] #{topic.status}: #{topic.title} (/topics/#{topic.slug})")

          {:error, reason} ->
            Mix.raise("Failed to generate brief: #{format_error(reason)}")
        end
    end
  end

  defp maybe_put(opts, _key, nil), do: opts
  defp maybe_put(opts, key, value), do: Keyword.put(opts, key, value)

  defp format_error(:no_articles),
    do: "No recent articles found. Run `mix one_topic.fetch_news` first."

  defp format_error(:missing_api_key), do: "OPENCODE_API_KEY is not configured."
  defp format_error({:http_error, status, msg}), do: "HTTP #{status}: #{msg}"
  defp format_error(other), do: inspect(other)
end
