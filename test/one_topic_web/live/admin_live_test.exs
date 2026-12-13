defmodule OneTopicWeb.AdminLiveTest do
  use OneTopicWeb.ConnCase, async: false

  import Phoenix.LiveViewTest
  import OneTopic.NewsFixtures

  alias OneTopic.News

  test "admin requires basic auth", %{conn: conn} do
    assert conn |> get(~p"/admin") |> response(401)
  end

  test "admin lists topics", %{conn: conn} do
    topic_fixture(%{title: "An admin topic"})

    {:ok, view, html} = live(admin_conn(conn), ~p"/admin")

    assert html =~ "An admin topic"
    assert has_element?(view, "#admin-topics")
  end

  test "admin can send the daily email", %{conn: conn} do
    topic_fixture(%{title: "Today's brief"})
    _subscriber = subscriber_fixture(%{confirmed: true})

    {:ok, view, _html} = live(admin_conn(conn), ~p"/admin")

    html =
      view
      |> element("button[phx-click=send_daily]")
      |> render_click()

    assert html =~ "Sent 1 emails"
  end

  test "creating a topic from the admin form publishes it", %{conn: conn} do
    params = %{
      title: "A new test brief",
      summary: "A clear one-sentence summary.",
      bullets_text: "First point.\nSecond point.\nThird point.",
      why_matters: "This is why it matters.",
      glossary_text: "regulation = a rule made by a government",
      category: "World",
      level: "B1",
      read_seconds: "90",
      published_on: Date.to_iso8601(Date.utc_today()),
      status: "published"
    }

    {:ok, view, _html} = live(admin_conn(conn), ~p"/admin/topics/new")

    view
    |> form("#topic-form", topic: params)
    |> render_submit()

    assert_redirect(view, ~p"/admin")

    topic = News.get_today_topic()
    assert topic.title == "A new test brief"
    assert topic.status == :published
    assert [%{term: "regulation"}] = topic.glossary_terms
  end

  test "shows fetched candidate headlines", %{conn: conn} do
    {:ok, source} =
      News.create_source(%{
        name: "Test Feed",
        feed_url: "https://example.com/feed",
        category: "World"
      })

    now = DateTime.utc_now() |> DateTime.truncate(:second)

    {:ok, _article} =
      News.create_article(source, %{
        title: "A candidate headline",
        url: "https://example.com/story",
        summary: "Short summary.",
        fetched_at: now
      })

    {:ok, _view, html} = live(admin_conn(conn), ~p"/admin/candidates")

    assert html =~ "A candidate headline"
    assert html =~ "Use this story"
  end

  test "prefills the form from a candidate headline", %{conn: conn} do
    {:ok, source} =
      News.create_source(%{
        name: "Test Feed",
        feed_url: "https://example.com/feed",
        category: "World"
      })

    now = DateTime.utc_now() |> DateTime.truncate(:second)

    {:ok, article} =
      News.create_article(source, %{
        title: "A candidate headline",
        url: "https://example.com/story",
        summary: "Short summary.",
        fetched_at: now
      })

    {:ok, _view, html} =
      live(admin_conn(conn), ~p"/admin/topics/new?#{[article_id: article.id]}")

    assert html =~ "A candidate headline"
    assert html =~ "Short summary."
  end

  test "admin AI generate brief shows helpful notice when OPENCODE_API_KEY is missing", %{
    conn: conn
  } do
    source = source_fixture(%{name: "BBC World", locale: "en"})
    _article = article_fixture(source, %{title: "Headline waiting for AI"})

    {:ok, view, _html} = live(admin_conn(conn), ~p"/admin")

    assert has_element?(view, "#ai-generate-brief-btn")

    view
    |> element("#ai-generate-brief-btn")
    |> render_click()

    html = render_async(view)
    assert html =~ "OPENCODE_API_KEY"
  end

  test "admin can save, preserve, pick preset, and clear OpenCode Go AI settings", %{conn: conn} do
    {:ok, view, _html} = live(admin_conn(conn), ~p"/admin/settings")

    assert has_element?(view, "#ai-settings-status")
    assert has_element?(view, "#autopilot-status")
    assert has_element?(view, "#ai-settings-form")
    assert has_element?(view, "#test-ai-connection-btn")
    assert has_element?(view, "#run-autopilot-btn")

    # Click a preset model chip
    view
    |> element("#preset-model-glm-5\\.3")
    |> render_click()

    # Save API key + model
    html =
      view
      |> form("#ai-settings-form",
        ai_setting: %{
          api_key: "sk-live-secret-key-4321",
          base_url: "https://opencode.ai/inference/go/openai/v1",
          model: "glm-5.3"
        }
      )
      |> render_submit()

    assert html =~ "Saved AI settings (glm-5.3)."
    assert html =~ "sk-l••••4321"
    # Never echo the plaintext API key back into the rendered DOM
    refute html =~ "sk-live-secret-key-4321"

    saved = News.get_ai_setting()
    assert saved.api_key == "sk-live-secret-key-4321"
    assert saved.model == "glm-5.3"
    assert saved.auto_publish == true

    # Re-saving with blank api_key preserves the stored key and can toggle auto_publish
    view
    |> form("#ai-settings-form",
      ai_setting: %{
        api_key: "",
        base_url: "https://opencode.ai/inference/go/openai/v1",
        model: "deepseek-v4.1-flash",
        auto_publish: "false"
      }
    )
    |> render_submit()

    updated = News.get_ai_setting()
    assert updated.api_key == "sk-live-secret-key-4321"
    assert updated.model == "deepseek-v4.1-flash"
    assert updated.auto_publish == false

    # Checking clear_api_key removes the saved key from the database
    view
    |> form("#ai-settings-form",
      ai_setting: %{
        api_key: "",
        clear_api_key: "true",
        base_url: "https://opencode.ai/inference/go/openai/v1",
        model: "deepseek-v4.1-flash"
      }
    )
    |> render_submit()

    cleared = News.get_ai_setting()
    assert is_nil(cleared.api_key)
  end
end
