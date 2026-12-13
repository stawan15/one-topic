defmodule OneTopic.NewsTest do
  use OneTopic.DataCase, async: true

  import OneTopic.NewsFixtures

  alias OneTopic.News
  alias OneTopic.News.Topic

  describe "topics" do
    test "get_today_topic returns the latest published topic up to today" do
      older =
        topic_fixture(%{
          title: "An older brief",
          published_on: Date.add(Date.utc_today(), -1)
        })

      today = topic_fixture(%{title: "Today's brief", published_on: Date.utc_today()})
      _draft = topic_fixture(%{title: "A draft", status: :draft})

      assert News.get_today_topic().id == today.id
      assert News.get_previous_topic(today).id == older.id
    end

    test "save_topic stores bullets and glossary terms" do
      topic =
        topic_fixture(%{
          bullets: ["First", "Second"],
          glossary_terms: [
            %{"term" => "regulation", "definition" => "a rule made by a government"}
          ]
        })

      assert topic.bullets == ["First", "Second"]
      assert [%{term: "regulation"}] = topic.glossary_terms
    end

    test "topics are filtered by language" do
      english = topic_fixture(%{title: "English brief", locale: "en"})
      thai = topic_fixture(%{title: "Thai brief", locale: "th"})

      assert News.get_today_topic("en").id == english.id
      assert News.get_today_topic("th").id == thai.id
      assert News.get_previous_topic(thai) == nil
    end

    test "a Thai title gets a usable slug" do
      assert {:ok, topic} =
               News.save_topic(
                 %Topic{},
                 %{
                   title: "ทดสอบหัวข้อ",
                   summary: "สรุปสั้น ๆ",
                   bullets: ["ประเด็นแรก", "ประเด็นที่สอง"],
                   why_matters: "เพราะเรื่องนี้สำคัญ",
                   category: "World",
                   locale: "th",
                   published_on: Date.utc_today(),
                   status: :published
                 },
                 []
               )

      assert topic.slug =~ "ทดสอบหัวข้อ"
      assert topic.slug =~ ~r/^\d{4}-\d{2}-\d{2}-/
    end

    test "a published topic needs the full brief" do
      assert {:error, changeset} =
               News.save_topic(
                 %Topic{},
                 %{
                   title: "No body",
                   status: :published,
                   published_on: Date.utc_today(),
                   category: "World"
                 },
                 []
               )

      errors = errors_on(changeset)
      assert errors.summary
      assert errors.bullets
      assert errors.why_matters
    end
  end

  describe "sources and candidates" do
    test "articles are listed as candidates and can be ignored" do
      {:ok, source} =
        News.create_source(%{
          name: "Test Feed",
          feed_url: "https://example.com/feed",
          category: "World"
        })

      now = DateTime.utc_now() |> DateTime.truncate(:second)

      assert {:ok, _article} =
               News.create_article(source, %{
                 title: "A headline",
                 url: "https://example.com/story",
                 summary: "A short summary.",
                 fetched_at: now
               })

      assert [article] = News.list_candidate_articles()
      assert article.title == "A headline"
      assert article.source.name == "Test Feed"

      assert {:ok, _article} = News.ignore_article(article)
      assert News.list_candidate_articles() == []
    end
  end

  describe "subscribers" do
    test "subscribe normalizes the email and confirmation sets confirmed_at" do
      assert {:ok, subscriber} = News.subscribe("  Test@Example.com ")
      assert subscriber.email == "test@example.com"
      refute subscriber.confirmed_at

      assert {:ok, confirmed} = News.confirm_subscriber(subscriber.confirmation_token)
      assert confirmed.confirmed_at
    end

    test "subscribing the same email twice returns the same subscriber" do
      assert {:ok, first} = News.subscribe("same@example.com")
      assert {:ok, second} = News.subscribe("SAME@example.com")
      assert first.id == second.id
    end

    test "unsubscribe removes the subscriber" do
      subscriber = subscriber_fixture(%{confirmed: true})
      assert {:ok, _subscriber} = News.unsubscribe(subscriber.unsubscribe_token)
      assert {:error, :not_found} = News.unsubscribe(subscriber.unsubscribe_token)
    end
  end

  describe "deliveries" do
    test "record_delivery marks the topic as sent for that subscriber" do
      topic = topic_fixture()
      subscriber = subscriber_fixture(%{confirmed: true})

      refute News.delivery_exists?(subscriber, topic)
      assert {:ok, _delivery} = News.record_delivery(subscriber, topic)
      assert News.delivery_exists?(subscriber, topic)
    end
  end
end
