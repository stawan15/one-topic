defmodule OneTopicWeb.NewsLiveTest do
  use OneTopicWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import OneTopic.NewsFixtures

  test "shows recent headlines on the homepage and filters to cyber", %{conn: conn} do
    thai_source = source_fixture(%{name: "Thai Feed", locale: "th", category: "World"})
    thai = article_fixture(thai_source, %{title: "ข่าวไทยทดสอบ"})

    cyber_source = source_fixture(%{name: "Cyber Feed", locale: "en", category: "Cyber"})

    cyber =
      article_fixture(cyber_source, %{
        title: "CVE-2026-1234 test",
        image_url: "https://example.com/cyber.jpg"
      })

    {:ok, view, html} = live(conn, ~p"/")

    assert html =~ "CVE-2026-1234 test"
    assert html =~ "ข่าวไทยทดสอบ"
    assert has_element?(view, "#news-deck")
    assert has_element?(view, "img[data-news-image][src='https://example.com/cyber.jpg']")

    view
    |> element("button[phx-value-filter=cyber]")
    |> render_click()

    assert has_element?(view, "#news-card-0[data-open-key='#{cyber.id}']")
    refute render(view) =~ thai.title
  end

  test "opens the original article", %{conn: conn} do
    source = source_fixture(%{category: "Cyber"})
    article = article_fixture(source, %{url: "https://example.com/cyber-story"})

    {:ok, view, _html} = live(conn, ~p"/")

    view
    |> render_hook("open", %{"key" => to_string(article.id)})

    assert_redirect(view, "https://example.com/cyber-story")
  end

  test "uses Thai for readers who chose Thai", %{conn: conn} do
    source = source_fixture(%{locale: "th"})
    _article = article_fixture(source, %{title: "พาดหัวภาษาไทย"})
    conn = Plug.Test.init_test_session(conn, %{"locale" => "th"})

    {:ok, _view, html} = live(conn, ~p"/")

    assert html =~ "พาดหัวภาษาไทย"
    assert html =~ "เกิดอะไรขึ้นตอนนี้"
  end

  test "renders swipe stamps and character fallback art", %{conn: conn} do
    cyber_source = source_fixture(%{name: "Cyber Desk", locale: "en", category: "Cyber"})
    _article = article_fixture(cyber_source, %{title: "Fallback artwork card", image_url: nil})

    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "#news-card-0 [data-stamp='next']")
    assert has_element?(view, "#news-card-0 [data-stamp='prev']")
    assert has_element?(view, "#news-card-0 img[src='/images/art/cat-cyber.jpg']")
  end
end
