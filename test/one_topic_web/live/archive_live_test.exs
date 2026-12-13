defmodule OneTopicWeb.ArchiveLiveTest do
  use OneTopicWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import OneTopic.NewsFixtures

  test "lists published topics and hides drafts", %{conn: conn} do
    topic_fixture(%{
      title: "First brief",
      published_on: Date.add(Date.utc_today(), -1)
    })

    topic_fixture(%{title: "Second brief"})
    _draft = topic_fixture(%{title: "Draft brief", status: :draft})

    {:ok, view, html} = live(conn, ~p"/archive")

    assert html =~ "First brief"
    assert html =~ "Second brief"
    refute html =~ "Draft brief"
    assert has_element?(view, "#archive")
  end
end
