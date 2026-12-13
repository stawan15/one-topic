defmodule OneTopic.NewsFixtures do
  @moduledoc """
  Test helpers for topics and subscribers.
  """

  alias OneTopic.News
  alias OneTopic.News.Topic

  def topic_fixture(attrs \\ %{}) do
    attrs = Map.new(attrs)
    unique = System.unique_integer([:positive])
    glossary_terms = Map.get(attrs, :glossary_terms, [])

    attrs =
      attrs
      |> Map.drop([:glossary_terms, "glossary_terms"])
      |> Enum.into(%{
        title: "Test topic #{unique}",
        slug: "test-topic-#{unique}",
        summary: "A short summary of the test topic.",
        bullets: ["First point.", "Second point.", "Third point."],
        why_matters: "This is why the test topic matters.",
        category: "World",
        level: "B1",
        read_seconds: 90,
        locale: "en",
        published_on: Date.utc_today(),
        status: :published
      })

    {:ok, topic} = News.save_topic(%Topic{}, attrs, glossary_terms)
    topic
  end

  def source_fixture(attrs \\ %{}) do
    unique = System.unique_integer([:positive])

    attrs =
      attrs
      |> Map.new()
      |> Enum.into(%{
        name: "Test Source #{unique}",
        feed_url: "https://example.com/feed-#{unique}.xml",
        category: "World",
        locale: "en"
      })

    {:ok, source} = News.create_source(attrs)
    source
  end

  def article_fixture(source, attrs \\ %{}) do
    unique = System.unique_integer([:positive])

    attrs =
      attrs
      |> Map.new()
      |> Enum.into(%{
        title: "Test headline #{unique}",
        url: "https://example.com/story-#{unique}",
        summary: "A short summary.",
        fetched_at: DateTime.utc_now() |> DateTime.truncate(:second)
      })

    {:ok, article} = News.create_article(source, attrs)
    article
  end

  def subscriber_fixture(attrs \\ %{}) do
    attrs = Map.new(attrs)
    email = Map.get(attrs, :email, "reader#{System.unique_integer([:positive])}@example.com")
    confirmed? = Map.get(attrs, :confirmed, false)
    locale = Map.get(attrs, :locale, "en")

    {:ok, subscriber} = News.subscribe(email, locale)

    if confirmed? do
      {:ok, subscriber} = News.confirm_subscriber(subscriber.confirmation_token)
      subscriber
    else
      subscriber
    end
  end

  def admin_conn(conn) do
    config = Application.get_env(:one_topic, :admin_auth, [])
    username = config[:username] || "admin"
    password = config[:password] || "admin"
    credentials = Base.encode64("#{username}:#{password}")

    Plug.Conn.put_req_header(conn, "authorization", "Basic #{credentials}")
  end
end
