defmodule Mix.Tasks.OneTopic.FetchNews do
  use Mix.Task

  @shortdoc "Fetches the latest headlines from active RSS sources"

  @moduledoc """
  Fetches the latest headlines from every active source.

      mix one_topic.fetch_news

  Run this from a scheduler each morning, or use the "Fetch latest news"
  button in the admin.
  """

  @impl Mix.Task
  def run(_args) do
    Mix.Task.run("app.start")

    result = OneTopic.News.Fetcher.fetch_all()

    IO.puts("Fetched #{result.fetched} headlines from #{result.sources} sources.")

    Enum.each(result.errors, fn {name, reason} ->
      IO.puts("  #{name}: #{inspect(reason)}")
    end)
  end
end
