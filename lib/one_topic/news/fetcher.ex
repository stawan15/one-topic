defmodule OneTopic.News.Fetcher do
  @moduledoc """
  Fetches headlines from the active RSS/Atom sources.

  The app stores only the headline, a short summary, the original URL, and the
  source. The editor writes the final brief and links back to the publisher.
  """

  import SweetXml

  alias OneTopic.News

  @user_agent "OneTopic/0.1 (daily news brief; contact: hello@one-topic.example)"
  @max_summary 1200

  def fetch_all do
    sources = News.list_active_sources()

    results =
      sources
      |> Task.async_stream(&fetch_source/1, timeout: :infinity, max_concurrency: 4)
      |> Enum.map(fn
        {:ok, result} -> result
        {:exit, reason} -> {:error, {:task, reason}}
      end)

    fetched =
      Enum.reduce(results, 0, fn
        {:ok, count}, acc -> acc + count
        _, acc -> acc
      end)

    errors = for {:error, error} <- results, do: error

    %{sources: length(sources), fetched: fetched, errors: errors}
  end

  def fetch_source(source) do
    case Req.get(source.feed_url,
           receive_timeout: 20_000,
           headers: [{"user-agent", @user_agent}]
         ) do
      {:ok, %{status: 200, body: body}} ->
        with {:ok, entries} <- parse_feed(body) do
          entries
          |> Enum.map(&build_article(source, &1))
          |> Enum.reject(&is_nil/1)
          |> Enum.uniq_by(& &1.url)
          |> Enum.each(&News.create_article(source, &1))

          {:ok, _} = News.touch_source(source)
          {:ok, length(entries)}
        else
          {:error, reason} -> {:error, {source.name, reason}}
        end

      {:ok, %{status: status}} ->
        {:error, {source.name, "HTTP #{status}"}}

      {:error, reason} ->
        {:error, {source.name, reason}}
    end
  end

  defp parse_feed(xml) do
    doc = parse(xml)

    entries =
      doc
      |> xpath(
        ~x"//item"l,
        title: ~x"./title/text()"s,
        url: ~x"./link/text()"s,
        guid: ~x"./guid/text()"s,
        summary: ~x"./description/text()"s,
        published: ~x"./pubDate/text()"s
      )

    entries =
      if entries == [] do
        doc
        |> xpath(
          ~x"//entry"l,
          title: ~x"./title/text()"s,
          url: ~x"./link/@href"s,
          guid: ~x"./id/text()"s,
          summary: ~x"./summary/text()"s,
          published: ~x"./updated/text()"s
        )
      else
        entries
      end

    {:ok, entries}
  rescue
    error -> {:error, Exception.message(error)}
  end

  defp build_article(_source, entry) do
    title = clean_text(entry[:title])
    url = clean_url(entry[:url] || entry[:guid])
    summary = entry[:summary] |> clean_text() |> String.slice(0, @max_summary)

    if title == "" or url == "" do
      nil
    else
      %{
        title: title,
        url: url,
        summary: summary,
        published_at: parse_date(entry[:published]),
        fetched_at: now()
      }
    end
  end

  defp clean_text(nil), do: ""

  defp clean_text(value) do
    value
    |> to_string()
    |> String.replace(~r/<[^>]*>/s, " ")
    |> String.replace("&amp;", "&")
    |> String.replace("&lt;", "<")
    |> String.replace("&gt;", ">")
    |> String.replace("&quot;", "\"")
    |> String.replace("&#39;", "'")
    |> String.replace("&apos;", "'")
    |> String.replace("&nbsp;", " ")
    |> decode_numeric_entities()
    |> String.replace(~r/\s+/u, " ")
    |> String.trim()
  end

  defp decode_numeric_entities(text) do
    Regex.replace(~r/&#(\d+);/, text, fn _, code ->
      <<String.to_integer(code)::utf8>>
    end)
  end

  defp clean_url(url) when is_binary(url) do
    url = String.trim(url)

    cond do
      String.starts_with?(url, ["http://", "https://"]) -> url
      String.starts_with?(url, "//") -> "https:" <> url
      true -> ""
    end
  end

  defp clean_url(_), do: ""

  defp parse_date(nil), do: nil

  defp parse_date(value) when is_binary(value) do
    value = String.trim(value)

    case DateTime.from_iso8601(value) do
      {:ok, datetime, _} ->
        datetime

      _ ->
        case NaiveDateTime.from_iso8601(value) do
          {:ok, naive} -> DateTime.from_naive!(naive, "Etc/UTC")
          _ -> parse_rfc822(value)
        end
    end
  end

  defp parse_date(_), do: nil

  defp parse_rfc822(value) do
    months = %{
      "Jan" => 1,
      "Feb" => 2,
      "Mar" => 3,
      "Apr" => 4,
      "May" => 5,
      "Jun" => 6,
      "Jul" => 7,
      "Aug" => 8,
      "Sep" => 9,
      "Oct" => 10,
      "Nov" => 11,
      "Dec" => 12
    }

    case Regex.run(~r/(\d{1,2})\s+(\w{3})\s+(\d{4})\s+(\d{2}):(\d{2}):(\d{2})/, value) do
      [_, day, month, year, hour, minute, second] ->
        with month when not is_nil(month) <- Map.get(months, month),
             {:ok, date} <-
               Date.new(String.to_integer(year), month, String.to_integer(day)),
             {:ok, time} <-
               Time.new(
                 String.to_integer(hour),
                 String.to_integer(minute),
                 String.to_integer(second)
               ) do
          DateTime.new!(date, time, "Etc/UTC")
        else
          _ -> nil
        end

      _ ->
        nil
    end
  end

  defp now, do: DateTime.utc_now() |> DateTime.truncate(:second)
end
