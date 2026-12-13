defmodule OneTopicWeb.SwipeLiveTest do
  use OneTopicWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import OneTopic.NewsFixtures

  test "swipes forward and back through the deck", %{conn: conn} do
    older =
      topic_fixture(%{
        title: "Older swipe brief",
        published_on: Date.add(Date.utc_today(), -1)
      })

    newest = topic_fixture(%{title: "Newest swipe brief"})

    {:ok, view, html} = live(conn, ~p"/swipe")

    assert html =~ "Newest swipe brief"
    assert has_element?(view, "#swipe-card-0[data-open-key='#{newest.slug}']")

    view
    |> element("button[phx-click=next]")
    |> render_click()

    assert has_element?(view, "#swipe-card-0[data-open-key='#{older.slug}']")

    view
    |> element("button[phx-click=prev]")
    |> render_click()

    assert has_element?(view, "#swipe-card-0[data-open-key='#{newest.slug}']")
  end

  test "uses Thai for readers who chose Thai", %{conn: conn} do
    topic_fixture(%{title: "เรื่องไทยสำหรับปัด", locale: "th"})
    conn = Plug.Test.init_test_session(conn, %{"locale" => "th"})

    {:ok, _view, html} = live(conn, ~p"/swipe")

    assert html =~ "เรื่องไทยสำหรับปัด"
    assert html =~ "ปัดอ่าน"
  end
end
