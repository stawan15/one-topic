defmodule OneTopicWeb.TopicLiveTest do
  use OneTopicWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import OneTopic.NewsFixtures

  alias OneTopic.News
  alias OneTopic.News.Topic

  test "shows a published topic", %{conn: conn} do
    topic = topic_fixture(%{title: "A past brief"})

    {:ok, _view, html} = live(conn, ~p"/topics/#{topic.slug}")

    assert html =~ "A past brief"
  end

  test "shows a topic with a Thai slug", %{conn: conn} do
    assert {:ok, topic} =
             News.save_topic(
               %Topic{},
               %{
                 title: "ทดสอบเส้นทางภาษาไทย",
                 summary: "สรุปภาษาไทย",
                 bullets: ["ประเด็นแรก", "ประเด็นที่สอง"],
                 why_matters: "เพราะเรื่องนี้สำคัญ",
                 category: "World",
                 locale: "th",
                 published_on: Date.utc_today(),
                 status: :published
               },
               []
             )

    {:ok, _view, html} = live(conn, ~p"/topics/#{topic.slug}")

    assert html =~ "ทดสอบเส้นทางภาษาไทย"
  end

  test "shows a friendly not-found page", %{conn: conn} do
    {:ok, _view, html} = live(conn, ~p"/topics/does-not-exist")

    assert html =~ "This brief is not here."
  end
end
