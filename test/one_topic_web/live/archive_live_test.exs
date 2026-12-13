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

  test "shows Thai briefs when Thai is selected", %{conn: conn} do
    topic_fixture(%{title: "บรีฟในคลังภาษาไทย", locale: "th"})
    topic_fixture(%{title: "English archive brief", locale: "en"})
    conn = Plug.Test.init_test_session(conn, %{"locale" => "th"})

    {:ok, _view, html} = live(conn, ~p"/archive")

    assert html =~ "บรีฟในคลังภาษาไทย"
    refute html =~ "English archive brief"
    assert html =~ "คลังข่าว"
  end
end
