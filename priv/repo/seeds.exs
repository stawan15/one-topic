# Demo content for One Topic.
#
# These are accurate explainers and a welcome brief, not breaking news.
# Replace them with real daily topics from the admin page.

import Ecto.Query

alias OneTopic.News
alias OneTopic.News.{Source, Topic}
alias OneTopic.Repo

today = Date.utc_today()

seed = fn attrs, glossary_terms ->
  if Repo.exists?(from t in Topic, where: t.slug == ^attrs.slug) do
    IO.puts("Skipping #{attrs.slug} (already exists)")
  else
    case News.save_topic(%Topic{}, attrs, glossary_terms) do
      {:ok, topic} ->
        IO.puts("Seeded: #{topic.title}")

      {:error, changeset} ->
        raise "Could not seed #{attrs.slug}: #{inspect(changeset.errors)}"
    end
  end
end

seed.(
  %{
    title: "Welcome to One Topic",
    slug: "welcome-to-one-topic",
    summary: "One Topic gives you one important news story each day in about 90 seconds.",
    bullets: [
      "One topic, not an endless feed.",
      "Simple English, short sentences.",
      "Read it, listen to it, or get it by email."
    ],
    why_matters:
      "The news can feel too big and too fast. One Topic helps you understand one thing well. Then you can go back to your day.",
    category: "About",
    level: "A2",
    read_seconds: 60,
    source_name: "One Topic",
    source_url: nil,
    published_on: today,
    status: :published
  },
  [
    %{term: "brief", definition: "A short summary of the important parts."},
    %{term: "topic", definition: "The subject you are reading about."}
  ]
)

seed.(
  %{
    title: "Why the ocean is getting warmer",
    slug: "why-the-ocean-is-getting-warmer",
    summary:
      "The ocean absorbs most of the extra heat on Earth. Warmer water changes life in the sea.",
    bullets: [
      "The ocean takes in about 90% of the extra heat.",
      "Warmer water can harm coral reefs.",
      "Warm water takes up more space, so sea levels rise."
    ],
    why_matters:
      "Millions of people get food and work from the ocean. Warmer water can change fishing, weather, and coastlines.",
    category: "Science",
    level: "B1",
    read_seconds: 90,
    source_name: "NASA",
    source_url: "https://science.nasa.gov/climate-change/evidence/",
    published_on: Date.add(today, -1),
    status: :published
  },
  [
    %{term: "absorb", definition: "To take in something, like heat or water."},
    %{
      term: "coral reef",
      definition: "A large structure in the sea made by tiny animals. Many fish live there."
    }
  ]
)

seed.(
  %{
    title: "What is inflation?",
    slug: "what-is-inflation",
    summary: "Inflation means prices are going up. Your money buys less than before.",
    bullets: [
      "Inflation is the rate at which prices rise.",
      "It is measured by tracking the price of many common goods.",
      "Central banks often raise interest rates to slow it down."
    ],
    why_matters:
      "Inflation changes how much you can buy. It affects food, rent, travel, and savings. It is one reason prices feel different each year.",
    category: "Business",
    level: "B1",
    read_seconds: 90,
    source_name: "IMF",
    source_url:
      "https://www.imf.org/en/Publications/fandd/issues/Series/Back-to-Basics/Inflation",
    published_on: Date.add(today, -2),
    status: :published
  },
  [
    %{term: "inflation", definition: "A general rise in prices over time."},
    %{
      term: "interest rate",
      definition: "The price you pay to borrow money, or the money you earn by saving it."
    }
  ]
)

sources = [
  %{
    name: "BBC World",
    feed_url: "https://feeds.bbci.co.uk/news/world/rss.xml",
    category: "World"
  },
  %{
    name: "BBC Technology",
    feed_url: "https://feeds.bbci.co.uk/news/technology/rss.xml",
    category: "Technology"
  },
  %{
    name: "The Guardian World",
    feed_url: "https://www.theguardian.com/world/rss",
    category: "World"
  },
  %{
    name: "The Guardian Science",
    feed_url: "https://www.theguardian.com/science/rss",
    category: "Science"
  },
  %{name: "NPR News", feed_url: "https://feeds.npr.org/1001/rss.xml", category: "World"},
  %{
    name: "Al Jazeera",
    feed_url: "https://www.aljazeera.com/xml/rss/all.xml",
    category: "World"
  },
  %{
    name: "Ars Technica",
    feed_url: "https://feeds.arstechnica.com/arstechnica/index",
    category: "Technology"
  },
  %{name: "NASA", feed_url: "https://www.nasa.gov/feed/", category: "Science"},
  %{name: "ESPN", feed_url: "https://www.espn.com/espn/rss/news", category: "Sports"}
]

Enum.each(sources, fn attrs ->
  if Repo.exists?(from s in Source, where: s.feed_url == ^attrs.feed_url) do
    IO.puts("Skipping source #{attrs.name} (already exists)")
  else
    %Source{}
    |> Source.changeset(attrs)
    |> Repo.insert!()

    IO.puts("Seeded source: #{attrs.name}")
  end
end)
