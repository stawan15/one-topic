defmodule OneTopic.News.BriefGeneratorTest do
  use OneTopic.DataCase, async: true

  import OneTopic.NewsFixtures

  alias OneTopic.News
  alias OneTopic.News.{AISetting, BriefGenerator}

  test "returns :missing_api_key when OPENCODE_API_KEY is not configured" do
    source = source_fixture(%{name: "BBC World", category: "World", locale: "en"})
    article = article_fixture(source, %{title: "Global climate summit opens"})

    assert {:error, :missing_api_key} = BriefGenerator.draft_from_article(article, api_key: "")
  end

  test "draft_from_article calls OpenCode Go chat/completions with deepseek-v4.1-flash" do
    source = source_fixture(%{name: "The Hacker News", category: "Cyber", locale: "en"})

    article =
      article_fixture(source, %{
        title: "Critical patch released for popular router firmware",
        summary: "Vendors urged administrators to update immediately after active exploitation.",
        url: "https://example.com/router-patch"
      })

    plug = fn conn ->
      assert conn.method == "POST"
      assert conn.request_path == "/inference/go/openai/v1/chat/completions"
      assert Plug.Conn.get_req_header(conn, "authorization") == ["Bearer test-opencode-key"]
      assert Plug.Conn.get_req_header(conn, "user-agent") == ["one-topic/0.1.0"]
      assert [session_id] = Plug.Conn.get_req_header(conn, "x-opencode-session")
      assert String.starts_with?(session_id, "one-topic-")

      {:ok, raw_body, conn} = Plug.Conn.read_body(conn)
      body = Jason.decode!(raw_body)

      assert body["model"] == "deepseek-v4.1-flash"
      assert body["reasoning_effort"] == "low"
      assert body["response_format"] == %{"type" => "json_object"}

      ai_json =
        Jason.encode!(%{
          "title" => "อัปเดตด่วน! พบช่องโหว่เราเตอร์ถูกโจมตีจริง",
          "summary" => "ผู้ผลิตออกแพตช์เร่งด่วนหลังพบผู้โจมตีใช้ช่องโหว่ในเราเตอร์ยอดนิยม",
          "bullets" => [
            "ผู้ผลิตออกอัปเดตความปลอดภัยเร่งด่วนสำหรับเฟิร์มแวร์เราเตอร์",
            "พบหลักฐานว่ามีการโจมตีจริงแล้วในโลกออนไลน์",
            "ผู้ดูแลระบบควรรีบติดตั้งอัปเดตทันที"
          ],
          "why_matters" =>
            "เราเตอร์เป็นประตูหลักของเครือข่าย หากถูกยึดครองผู้โจมตีอาจดักข้อมูลหรือเข้าถึงอุปกรณ์ภายในได้",
          "level" => "B1",
          "read_seconds" => 90,
          "glossary_terms" => [
            %{"term" => "เฟิร์มแวร์", "definition" => "ซอฟต์แวร์พื้นฐานที่ฝังอยู่ในอุปกรณ์ฮาร์ดแวร์"},
            %{"term" => "แพตช์", "definition" => "ไฟล์อัปเดตที่ออกเพื่อปิดช่องโหว่ความปลอดภัย"}
          ]
        })

      Req.Test.json(conn, %{
        "choices" => [
          %{
            "message" => %{
              "role" => "assistant",
              "reasoning_content" => "Selecting concise Thai phrasing...",
              "content" => "```json\n#{ai_json}\n```"
            }
          }
        ]
      })
    end

    assert {:ok, %{attrs: attrs, glossary_terms: terms}} =
             BriefGenerator.draft_from_article(article,
               locale: "th",
               api_key: "test-opencode-key",
               req_options: [plug: plug]
             )

    assert attrs.title == "อัปเดตด่วน! พบช่องโหว่เราเตอร์ถูกโจมตีจริง"
    assert attrs.locale == "th"
    assert attrs.category == "Cyber"
    assert attrs.source_name == "The Hacker News"
    assert attrs.source_url == "https://example.com/router-patch"
    assert attrs.status == :draft
    assert length(attrs.bullets) == 3
    assert length(terms) == 2
  end

  test "pick_and_generate selects a real article, saves a published brief, and marks it used" do
    source = source_fixture(%{name: "BBC Thai", category: "World", locale: "th"})

    article =
      article_fixture(source, %{
        title: "ธนาคารกลางคงอัตราดอกเบี้ยนโยบาย",
        summary: "คณะกรรมการมีมติเอกฉันท์คงดอกเบี้ยเพื่อประเมินแนวโน้มเงินเฟ้อ",
        url: "https://example.com/rate-hold"
      })

    plug = fn conn ->
      ai_json =
        Jason.encode!(%{
          "article_id" => article.id,
          "title" => "ธนาคารกลางมีมติคงดอกเบี้ยนโยบาย",
          "summary" => "คณะกรรมการคงดอกเบี้ยเพื่อติดตามทิศทางเงินเฟ้อและเศรษฐกิจ",
          "bullets" => [
            "ที่ประชุมลงมติเอกฉันท์คงอัตราดอกเบี้ยเดิม",
            "ระบุว่าต้องการรอดูตัวเลขเงินเฟ้อในช่วงถัดไป",
            "ตลาดเงินตอบรับค่อนข้างนิ่งหลังประกาศ"
          ],
          "why_matters" => "อัตราดอกเบี้ยส่งผลโดยตรงต่อค่างวดสินเชื่อบ้าน ดอกเบี้ยเงินฝาก และต้นทุนธุรกิจ",
          "level" => "B1",
          "read_seconds" => 90,
          "glossary_terms" => [
            %{"term" => "ดอกเบี้ยนโยบาย", "definition" => "อัตราดอกเบี้ยอ้างอิงที่ธนาคารกลางใช้กำกับเศรษฐกิจ"}
          ]
        })

      Req.Test.json(conn, %{
        "choices" => [%{"message" => %{"content" => ai_json}}]
      })
    end

    assert {:ok, topic} =
             BriefGenerator.pick_and_generate("th",
               publish: true,
               api_key: "test-opencode-key",
               req_options: [plug: plug]
             )

    assert topic.status == :published
    assert topic.locale == "th"
    assert topic.source_url == "https://example.com/rate-hold"
    assert [%{term: "ดอกเบี้ยนโยบาย"}] = topic.glossary_terms
    assert News.get_article!(article.id).status == :used
  end

  test "surfaces HTTP error messages cleanly" do
    source = source_fixture()
    article = article_fixture(source)

    plug = fn conn ->
      conn
      |> Plug.Conn.put_status(401)
      |> Req.Test.json(%{"error" => %{"message" => "Invalid API key"}})
    end

    assert {:error, {:http_error, 401, "Invalid API key"}} =
             BriefGenerator.draft_from_article(article,
               api_key: "bad-key",
               req_options: [plug: plug, retry: false]
             )
  end

  test "uses API key, base URL, and model saved in ai_settings without opts" do
    {:ok, saved} =
      News.save_ai_setting(%{
        "api_key" => "sk-opencode-db-secret-9876",
        "base_url" => "https://custom.opencode.test/go/v1",
        "model" => "glm-5.3"
      })

    assert AISetting.masked_api_key(saved) == "sk-o••••9876"

    status = BriefGenerator.status()
    assert status.configured? == true
    assert status.source == :database
    assert status.masked_key == "sk-o••••9876"
    assert status.base_url == "https://custom.opencode.test/go/v1"
    assert status.model == "glm-5.3"

    plug = fn conn ->
      assert conn.host == "custom.opencode.test"
      assert conn.request_path == "/go/v1/chat/completions"

      assert Plug.Conn.get_req_header(conn, "authorization") == [
               "Bearer sk-opencode-db-secret-9876"
             ]

      {:ok, raw_body, conn} = Plug.Conn.read_body(conn)
      body = Jason.decode!(raw_body)
      assert body["model"] == "glm-5.3"

      Req.Test.json(conn, %{
        "choices" => [%{"message" => %{"content" => ~s({"ok": true})}}]
      })
    end

    assert {:ok, "glm-5.3"} = BriefGenerator.test_connection(req_options: [plug: plug])

    # Updating model while leaving api_key blank preserves the saved key
    {:ok, updated} =
      News.save_ai_setting(%{
        "api_key" => "",
        "base_url" => "https://custom.opencode.test/go/v1",
        "model" => "deepseek-v4.1-flash"
      })

    assert updated.api_key == "sk-opencode-db-secret-9876"
    assert updated.model == "deepseek-v4.1-flash"

    # Explicit clear_api_key removes the saved key
    {:ok, cleared} =
      News.save_ai_setting(%{
        "api_key" => "",
        "clear_api_key" => "true",
        "base_url" => "https://custom.opencode.test/go/v1",
        "model" => "deepseek-v4.1-flash"
      })

    assert is_nil(cleared.api_key)
    assert BriefGenerator.status().source == :none
  end
end
