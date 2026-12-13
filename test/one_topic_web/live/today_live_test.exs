defmodule OneTopicWeb.TodayLiveTest do
  use OneTopicWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import OneTopic.NewsFixtures

  test "shows today's brief and past briefs archive on /brief", %{conn: conn} do
    topic_fixture(%{
      title: "Older brief",
      published_on: Date.add(Date.utc_today(), -1)
    })

    topic_fixture(%{
      title: "A clear headline",
      glossary_terms: [
        %{"term" => "regulation", "definition" => "a rule made by a government"}
      ]
    })

    _draft = topic_fixture(%{title: "Draft brief", status: :draft})

    {:ok, view, html} = live(conn, ~p"/brief")

    assert html =~ "A clear headline"
    assert html =~ "Older brief"
    refute html =~ "Draft brief"
    assert has_element?(view, "#brief")
    assert has_element?(view, "#what-happened")
    assert has_element?(view, "#why-it-matters")
    assert has_element?(view, "#words-to-know")
    assert has_element?(view, "#listen-button")
    assert has_element?(view, "#archive")
  end

  test "shows the Thai brief and archive when Thai is selected", %{conn: conn} do
    topic_fixture(%{title: "บรีฟภาษาไทย", locale: "th"})
    topic_fixture(%{title: "English brief", locale: "en"})
    conn = Plug.Test.init_test_session(conn, %{"locale" => "th"})

    {:ok, _view, html} = live(conn, ~p"/brief")

    assert html =~ "บรีฟภาษาไทย"
    assert html =~ "บรีฟวันนี้"
    assert html =~ "คลังข่าว"
    refute html =~ "English brief"
  end

  test "1 minute mode hides the long sections", %{conn: conn} do
    topic_fixture(%{
      glossary_terms: [
        %{"term" => "regulation", "definition" => "a rule made by a government"}
      ]
    })

    {:ok, view, _html} = live(conn, ~p"/brief")

    assert has_element?(view, "#why-it-matters")
    assert has_element?(view, "#words-to-know")

    view
    |> element("button[phx-value-mode=quick]")
    |> render_click()

    refute has_element?(view, "#why-it-matters")
    refute has_element?(view, "#words-to-know")
    assert has_element?(view, "#what-happened")
  end

  test "filters past briefs in the integrated archive by category", %{conn: conn} do
    topic_fixture(%{
      title: "World brief",
      category: "World",
      published_on: Date.add(Date.utc_today(), -1)
    })

    topic_fixture(%{title: "Cyber brief", category: "Cyber"})

    {:ok, view, _html} = live(conn, ~p"/brief")

    assert has_element?(view, "button[phx-value-category=Cyber]")

    view
    |> element("button[phx-value-category=Cyber]")
    |> render_click()

    assert has_element?(view, "#archive", "Cyber brief")
    refute has_element?(view, "#archive", "World brief")
  end
end
