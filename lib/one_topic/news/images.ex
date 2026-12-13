defmodule OneTopic.News.Images do
  @moduledoc """
  Fetches a fallback image (`og:image`) for articles whose RSS feed did not
  include one.

  Results are stored on the article, including a timestamp, so the same page is
  not fetched again for a week.
  """

  alias OneTopic.News.Article
  alias OneTopic.Repo

  @user_agent "OneTopic/0.1 (daily news brief; contact: hello@one-topic.example)"
  @max_age_days 7

  def fetch_and_cache(articles) do
    articles
    |> Task.async_stream(&fetch_one/1, timeout: 15_000, max_concurrency: 3)
    |> Enum.count(fn
      {:ok, :fetched} -> true
      _ -> false
    end)
  end

  def needs_fetch?(%Article{image_url: image_url} = article) do
    is_nil(image_url) and stale?(article.image_checked_at)
  end

  defp fetch_one(%Article{} = article) do
    if needs_fetch?(article) do
      image_url = fetch_og_image(article.url)

      case article
           |> Ecto.Changeset.change(image_url: image_url, image_checked_at: now())
           |> Repo.update() do
        {:ok, _article} -> :fetched
        {:error, _changeset} -> :error
      end
    else
      :skip
    end
  end

  defp stale?(nil), do: true

  defp stale?(%DateTime{} = checked_at) do
    DateTime.diff(DateTime.utc_now(), checked_at, :day) >= @max_age_days
  end

  defp fetch_og_image(url) do
    case Req.get(url, receive_timeout: 10_000, headers: [{"user-agent", @user_agent}]) do
      {:ok, %{status: status, body: body}} when status in 200..299 ->
        extract_og_image(body, url)

      _ ->
        nil
    end
  end

  defp extract_og_image(html, article_url) do
    patterns = [
      ~r/<meta[^>]+(?:property|name)=["'](?:og:image(?::(?:url|secure_url))?|twitter:image(?::src)?)["'][^>]+content=["']([^"']+)["']/i,
      ~r/<meta[^>]+content=["']([^"']+)["'][^>]+(?:property|name)=["'](?:og:image(?::(?:url|secure_url))?|twitter:image(?::src)?)["']/i,
      ~r/<link[^>]+rel=["']image_src["'][^>]+href=["']([^"']+)["']/i
    ]

    Enum.find_value(patterns, fn regex ->
      case Regex.run(regex, html) do
        [_, src] -> clean_image_url(src, article_url)
        _ -> nil
      end
    end)
  end

  defp clean_image_url(nil, _article_url), do: nil

  defp clean_image_url(src, article_url) do
    src = src |> to_string() |> String.trim() |> decode_entities()

    cond do
      src == "" -> nil
      String.starts_with?(src, ["http://", "https://"]) -> src
      String.starts_with?(src, "//") -> "https:" <> src
      String.starts_with?(src, ["/", "./", "../"]) -> merge_image_url(article_url, src)
      true -> nil
    end
  end

  defp decode_entities(value) do
    value
    |> String.replace("&amp;", "&")
    |> String.replace("&#38;", "&")
    |> String.replace("&quot;", "\"")
    |> String.replace("&#39;", "'")
  end

  defp merge_image_url(article_url, path) do
    case URI.parse(article_url) do
      %URI{scheme: scheme} = base when scheme in ["http", "https"] ->
        base |> URI.merge(path) |> URI.to_string()

      _ ->
        nil
    end
  end

  defp now, do: DateTime.utc_now() |> DateTime.truncate(:second)
end
