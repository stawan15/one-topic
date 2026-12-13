defmodule OneTopic.News.DefaultSources do
  @moduledoc """
  Default public RSS sources (Thai, World, Tech, Science, Sports, and Cyber).

  Shared between `priv/repo/seeds.exs` and `OneTopic.Release.seed_sources/0` so
  a fresh production database starts with all curated feeds automatically.
  """

  import Ecto.Query

  alias OneTopic.News.Source
  alias OneTopic.Repo

  @sources [
    %{
      name: "BBC World",
      feed_url: "https://feeds.bbci.co.uk/news/world/rss.xml",
      category: "World",
      locale: "en"
    },
    %{
      name: "BBC Technology",
      feed_url: "https://feeds.bbci.co.uk/news/technology/rss.xml",
      category: "Technology",
      locale: "en"
    },
    %{
      name: "The Guardian World",
      feed_url: "https://www.theguardian.com/world/rss",
      category: "World",
      locale: "en"
    },
    %{
      name: "The Guardian Science",
      feed_url: "https://www.theguardian.com/science/rss",
      category: "Science",
      locale: "en"
    },
    %{
      name: "NPR News",
      feed_url: "https://feeds.npr.org/1001/rss.xml",
      category: "World",
      locale: "en"
    },
    %{
      name: "Al Jazeera",
      feed_url: "https://www.aljazeera.com/xml/rss/all.xml",
      category: "World",
      locale: "en"
    },
    %{
      name: "Ars Technica",
      feed_url: "https://feeds.arstechnica.com/arstechnica/index",
      category: "Technology",
      locale: "en"
    },
    %{name: "NASA", feed_url: "https://www.nasa.gov/feed/", category: "Science", locale: "en"},
    %{
      name: "ESPN",
      feed_url: "https://www.espn.com/espn/rss/news",
      category: "Sports",
      locale: "en"
    },
    %{
      name: "BBC Thai",
      feed_url: "https://feeds.bbci.co.uk/thai/rss.xml",
      category: "World",
      locale: "th"
    },
    %{
      name: "ไทยรัฐ",
      feed_url: "https://www.thairath.co.th/rss/news",
      category: "World",
      locale: "th"
    },
    %{
      name: "ข่าวสด",
      feed_url: "https://www.khaosod.co.th/feed",
      category: "World",
      locale: "th"
    },
    %{
      name: "มติชน",
      feed_url: "https://www.matichon.co.th/feed",
      category: "World",
      locale: "th"
    },
    %{
      name: "ประชาไท",
      feed_url: "https://prachatai.com/rss",
      category: "Politics",
      locale: "th"
    },
    %{
      name: "The Standard",
      feed_url: "https://thestandard.co/feed/",
      category: "Culture",
      locale: "th"
    },
    %{
      name: "ประชาชาติธุรกิจ",
      feed_url: "https://www.prachachat.net/feed",
      category: "Business",
      locale: "th"
    },
    %{
      name: "อมรินทร์ทีวี",
      feed_url: "https://www.amarintv.com/rss/news",
      category: "World",
      locale: "th"
    },
    %{
      name: "Beartai",
      feed_url: "https://www.beartai.com/feed/",
      category: "Technology",
      locale: "th"
    },
    %{
      name: "Techsauce",
      feed_url: "https://techsauce.co/feed",
      category: "Technology",
      locale: "th"
    },
    %{
      name: "The Standard Tech",
      feed_url: "https://thestandard.co/category/tech/feed/",
      category: "Technology",
      locale: "th"
    },
    %{
      name: "The Hacker News",
      feed_url: "https://feeds.feedburner.com/TheHackersNews",
      category: "Cyber",
      locale: "en"
    },
    %{
      name: "BleepingComputer",
      feed_url: "https://www.bleepingcomputer.com/feed/",
      category: "Cyber",
      locale: "en"
    },
    %{
      name: "Krebs on Security",
      feed_url: "https://krebsonsecurity.com/feed/",
      category: "Cyber",
      locale: "en"
    },
    %{
      name: "The Record",
      feed_url: "https://therecord.media/feed/",
      category: "Cyber",
      locale: "en"
    },
    %{
      name: "CyberScoop",
      feed_url: "https://cyberscoop.com/feed/",
      category: "Cyber",
      locale: "en"
    },
    %{
      name: "Dark Reading",
      feed_url: "https://www.darkreading.com/rss.xml",
      category: "Cyber",
      locale: "en"
    },
    %{
      name: "SecurityWeek",
      feed_url: "https://www.securityweek.com/feed/",
      category: "Cyber",
      locale: "en"
    },
    %{
      name: "CISA Advisories",
      feed_url: "https://www.cisa.gov/cybersecurity-advisories/all.xml",
      category: "Cyber",
      locale: "en"
    },
    %{
      name: "SANS ISC",
      feed_url: "https://isc.sans.edu/rssfeed.xml",
      category: "Cyber",
      locale: "en"
    },
    %{
      name: "Exploit-DB",
      feed_url: "https://www.exploit-db.com/rss.xml",
      category: "Cyber",
      locale: "en"
    },
    %{
      name: "CVEfeed",
      feed_url: "https://cvefeed.io/rssfeed/latest.xml",
      category: "Cyber",
      locale: "en"
    },
    %{
      name: "The Register Security",
      feed_url: "https://www.theregister.com/security/headlines.atom",
      category: "Cyber",
      locale: "en"
    }
  ]

  def all, do: @sources

  @doc """
  Idempotently inserts any missing default RSS sources. Returns the count inserted.
  """
  def seed!(repo \\ Repo) do
    existing =
      from(s in Source, select: s.feed_url)
      |> repo.all()
      |> MapSet.new()

    @sources
    |> Enum.reject(&MapSet.member?(existing, &1.feed_url))
    |> Enum.reduce(0, fn attrs, count ->
      %Source{}
      |> Source.changeset(attrs)
      |> repo.insert!(on_conflict: :nothing, conflict_target: :feed_url)

      count + 1
    end)
  end
end
