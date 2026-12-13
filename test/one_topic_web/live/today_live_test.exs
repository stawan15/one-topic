defmodule OneTopicWeb.TodayLiveTest do
  use OneTopicWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import OneTopic.NewsFixtures

  test "shows today's brief", %{conn: conn} do
    topic_fixture(%{
      title: "A clear headline",
      glossary_terms: [
        %{"term" => "regulation", "definition" => "a rule made by a government"}
      ]
    })

    {:ok, view, html} = live(conn, ~p"/")

    assert html =~ "A clear headline"
    assert has_element?(view, "#brief")
    assert has_element?(view, "#what-happened")
    assert has_element?(view, "#why-it-matters")
    assert has_element?(view, "#words-to-know")
    assert has_element?(view, "#listen-button")
  end

  test "shows the Thai brief when Thai is selected", %{conn: conn} do
    topic_fixture(%{title: "บรีฟภาษาไทย", locale: "th"})
    conn = Plug.Test.init_test_session(conn, %{"locale" => "th"})

    {:ok, _view, html} = live(conn, ~p"/")

    assert html =~ "บรีฟภาษาไทย"
    assert html =~ "บรีฟวันนี้"
  end

  test "1 minute mode hides the long sections", %{conn: conn} do
    topic_fixture(%{
      glossary_terms: [
        %{"term" => "regulation", "definition" => "a rule made by a government"}
      ]
    })

    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "#why-it-matters")
    assert has_element?(view, "#words-to-know")

    view
    |> element("button[phx-value-mode=quick]")
    |> render_click()

    refute has_element?(view, "#why-it-matters")
    refute has_element?(view, "#words-to-know")
    assert has_element?(view, "#what-happened")
  end
end
