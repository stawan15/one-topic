defmodule OneTopicWeb.TopicLiveTest do
  use OneTopicWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import OneTopic.NewsFixtures

  test "shows a published topic", %{conn: conn} do
    topic = topic_fixture(%{title: "A past brief"})

    {:ok, _view, html} = live(conn, ~p"/topics/#{topic.slug}")

    assert html =~ "A past brief"
  end

  test "shows a friendly not-found page", %{conn: conn} do
    {:ok, _view, html} = live(conn, ~p"/topics/does-not-exist")

    assert html =~ "This brief is not here."
  end
end
