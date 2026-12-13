defmodule OneTopicWeb.SubscribeLiveTest do
  use OneTopicWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  test "subscribes and asks the reader to confirm", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/subscribe")

    assert html =~ "Get the next brief"

    view
    |> form("#subscribe-form", subscriber: %{email: "reader@example.com"})
    |> render_submit()

    html = render(view)
    assert html =~ "Check your inbox"
    assert html =~ "reader@example.com"
  end
end
