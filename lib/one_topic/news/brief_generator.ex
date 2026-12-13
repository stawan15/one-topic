defmodule OneTopic.News.BriefGenerator do
  @moduledoc """
  Generates structured 90-second daily briefs from real fetched RSS articles
  using the OpenCode Go OpenAI-compatible API (`deepseek-v4.1-flash`).

  Configure via environment variables:
    * `OPENCODE_API_KEY` (or `OPENCODE_GO_API_KEY`) — required API key
    * `OPENCODE_BASE_URL` — defaults to `https://opencode.ai/inference/go/openai/v1`
    * `OPENCODE_MODEL` — defaults to `deepseek-v4.1-flash`
  """

  alias OneTopic.News
  alias OneTopic.News.{AISetting, Article, Topic}
  alias OneTopicWeb.Locale

  @default_base_url AISetting.default_base_url()
  @default_model AISetting.default_model()
  @default_timeout 60_000
  @candidate_pool 20
  @user_agent "one-topic/0.1.0"

  @doc """
  Returns true when an OpenCode Go API key is configured (in Admin settings or env).
  """
  def configured?(opts \\ []) do
    case resolve_api_key(opts) do
      key when is_binary(key) and key != "" -> true
      _ -> false
    end
  end

  @doc """
  Returns the currently active model identifier.
  """
  def model(opts \\ []) do
    resolve_model(opts)
  end

  @doc """
  Returns the effective AI configuration status for the Admin settings screen.
  """
  def status do
    db_setting = fetch_db_setting()
    env_key = env_api_key()

    {key, source} =
      cond do
        present?(db_setting && db_setting.api_key) -> {db_setting.api_key, :database}
        present?(env_key) -> {env_key, :env}
        true -> {nil, :none}
      end

    %{
      configured?: present?(key),
      source: source,
      masked_key: AISetting.masked_api_key(key),
      base_url: resolve_base_url([], db_setting),
      model: resolve_model([], db_setting),
      auto_publish?: if(db_setting, do: db_setting.auto_publish != false, else: true)
    }
  end

  @doc """
  Verifies that the configured OpenCode Go endpoint, key, and model respond to a tiny ping.
  """
  def test_connection(opts \\ []) do
    messages = [
      %{"role" => "system", "content" => "Reply strictly with JSON: {\"ok\": true}"},
      %{"role" => "user", "content" => "ping"}
    ]

    case request_json(messages, Keyword.put_new(opts, :max_tokens, 512)) do
      {:ok, _payload} -> {:ok, resolve_model(opts)}
      {:error, reason} -> {:error, reason}
    end
  end

  @doc """
  Generates a structured brief draft (attrs + glossary terms) from a single
  real `%Article{}` without writing to the database.
  """
  def draft_from_article(%Article{} = article, opts \\ []) do
    article = ensure_source_loaded(article)
    locale = Locale.normalize(Keyword.get(opts, :locale) || article.source.locale || "en")
    status = if Keyword.get(opts, :publish, false), do: :published, else: :draft
    published_on = Keyword.get(opts, :published_on, Date.utc_today())

    messages = [
      %{"role" => "system", "content" => system_prompt(locale)},
      %{"role" => "user", "content" => single_article_prompt(article, locale)}
    ]

    with {:ok, payload} <- request_json(messages, opts),
         {:ok, normalized} <- normalize_brief(payload, article, locale, status, published_on) do
      {:ok, normalized}
    end
  end

  @doc """
  Generates and saves a `%Topic{}` from a specific `%Article{}` and marks
  the article as `:used`.
  """
  def create_from_article(%Article{} = article, opts \\ []) do
    with {:ok, %{attrs: attrs, glossary_terms: glossary_terms}} <-
           draft_from_article(article, opts),
         {:ok, topic} <- save_generated_topic(attrs, glossary_terms) do
      News.mark_article_used_by_url(article.url)
      {:ok, topic}
    end
  end

  @doc """
  Selects the single most important recent RSS article for the given locale,
  writes a 90-second brief with `deepseek-v4.1-flash`, saves the topic, and
  marks the chosen article as `:used`.
  """
  def pick_and_generate(locale, opts \\ []) do
    locale = Locale.normalize(locale)
    status = if Keyword.get(opts, :publish, false), do: :published, else: :draft
    published_on = Keyword.get(opts, :published_on, Date.utc_today())
    articles = candidate_pool(locale, Keyword.get(opts, :limit, @candidate_pool))

    if articles == [] do
      {:error, :no_articles}
    else
      messages = [
        %{"role" => "system", "content" => system_prompt(locale)},
        %{"role" => "user", "content" => pick_story_prompt(articles, locale)}
      ]

      with {:ok, payload} <- request_json(messages, opts),
           {:ok, article} <- resolve_chosen_article(payload, articles),
           {:ok, %{attrs: attrs, glossary_terms: glossary_terms}} <-
             normalize_brief(payload, article, locale, status, published_on),
           {:ok, topic} <- save_generated_topic(attrs, glossary_terms) do
        News.mark_article_used_by_url(article.url)
        {:ok, topic}
      end
    end
  end

  @doc """
  Generates briefs for the requested locales (defaults to `["th", "en"]`).
  """
  def generate_daily(opts \\ []) do
    locales = Keyword.get(opts, :locales, ~w(th en))
    opts = Keyword.put_new(opts, :session_id, generate_session_id())

    results =
      Enum.map(locales, fn locale ->
        {locale, pick_and_generate(locale, opts)}
      end)

    %{
      created: for({locale, {:ok, topic}} <- results, do: {locale, topic}),
      errors: for({locale, {:error, reason}} <- results, do: {locale, reason})
    }
  end

  ## Candidate selection

  defp candidate_pool(locale, limit) do
    primary_filter = if locale == "th", do: :th, else: :en

    fresh =
      primary_filter
      |> News.list_recent_articles(limit * 2)
      |> Enum.filter(&(&1.status == :new))
      |> Enum.take(limit)

    cond do
      fresh != [] ->
        fresh

      true ->
        News.list_recent_articles(:all, limit * 2)
        |> Enum.filter(&(&1.status == :new))
        |> Enum.take(limit)
        |> case do
          [] -> News.list_recent_articles(:all, limit)
          fallback -> fallback
        end
    end
  end

  defp resolve_chosen_article(payload, articles) do
    raw_id = Map.get(payload, "article_id")

    parsed_id =
      cond do
        is_integer(raw_id) ->
          raw_id

        is_binary(raw_id) ->
          case Integer.parse(String.trim(raw_id)) do
            {id, ""} -> id
            _ -> nil
          end

        true ->
          nil
      end

    case Enum.find(articles, &(&1.id == parsed_id)) || List.first(articles) do
      nil -> {:error, :no_articles}
      article -> {:ok, ensure_source_loaded(article)}
    end
  end

  defp ensure_source_loaded(%Article{source: %Ecto.Association.NotLoaded{}} = article) do
    News.get_article!(article.id)
  end

  defp ensure_source_loaded(%Article{} = article), do: article

  defp save_generated_topic(attrs, glossary_terms) do
    case News.save_topic(%Topic{}, attrs, glossary_terms) do
      {:ok, topic} ->
        {:ok, topic}

      {:error, %Ecto.Changeset{errors: errors} = changeset} ->
        if Keyword.has_key?(errors, :slug) do
          suffix = :crypto.strong_rand_bytes(3) |> Base.encode16(case: :lower)
          slug = "#{attrs.published_on}-#{attrs.locale}-#{suffix}"
          News.save_topic(%Topic{}, Map.put(attrs, :slug, slug), glossary_terms)
        else
          {:error, changeset}
        end
    end
  end

  ## OpenCode Go HTTP request via Req

  defp request_json(messages, opts) do
    db_setting = fetch_db_setting()

    case resolve_api_key(opts, db_setting) do
      key when is_binary(key) and key != "" ->
        base_url =
          opts
          |> resolve_base_url(db_setting)
          |> String.trim_trailing("/")

        url = base_url <> "/chat/completions"
        model_id = resolve_model(opts, db_setting)
        timeout = Keyword.get(opts, :receive_timeout, config(:receive_timeout, @default_timeout))

        body =
          %{
            "model" => model_id,
            "messages" => messages,
            "temperature" => 0.3,
            "reasoning_effort" => "low",
            "response_format" => %{"type" => "json_object"}
          }
          |> maybe_put_max_tokens(Keyword.get(opts, :max_tokens))

        session_id = Keyword.get(opts, :session_id) || generate_session_id()

        req_opts =
          [
            url: url,
            json: body,
            headers: [
              {"authorization", "Bearer #{key}"},
              {"accept", "application/json"},
              {"user-agent", @user_agent},
              {"x-opencode-session", session_id}
            ],
            receive_timeout: timeout,
            retry: :transient,
            max_retries: 1
          ] ++ Keyword.get(opts, :req_options, [])

        case Req.post(req_opts) do
          {:ok, %{status: status, body: resp_body}} when status in 200..299 ->
            extract_json_content(resp_body)

          {:ok, %{status: status, body: resp_body}} ->
            {:error, {:http_error, status, extract_error_message(resp_body)}}

          {:error, exception} ->
            {:error, {:request_failed, Exception.message(exception)}}
        end

      _ ->
        {:error, :missing_api_key}
    end
  end

  defp extract_json_content(%{"choices" => [%{"message" => %{"content" => content}} | _]})
       when is_binary(content) do
    decode_json_object(content)
  end

  defp extract_json_content(%{"choices" => [%{"message" => %{"content" => parts}} | _]})
       when is_list(parts) do
    parts
    |> Enum.map_join("", fn
      %{"text" => text} when is_binary(text) -> text
      text when is_binary(text) -> text
      _ -> ""
    end)
    |> decode_json_object()
  end

  defp extract_json_content(body), do: {:error, {:unexpected_response, body}}

  defp decode_json_object(text) do
    cleaned =
      text
      |> String.trim()
      |> strip_code_fence()
      |> String.trim()

    case Jason.decode(cleaned) do
      {:ok, map} when is_map(map) ->
        {:ok, map}

      _ ->
        # Fallback: extract outermost JSON object if prose surrounded it
        case Regex.run(~r/\{.*\}/s, cleaned) do
          [json_slice] ->
            case Jason.decode(json_slice) do
              {:ok, map} when is_map(map) -> {:ok, map}
              _ -> {:error, {:invalid_json, cleaned}}
            end

          _ ->
            {:error, {:invalid_json, cleaned}}
        end
    end
  end

  defp strip_code_fence(text) do
    text
    |> String.replace(~r/\A```(?:json)?\s*/i, "")
    |> String.replace(~r/\s*```\z/, "")
  end

  defp extract_error_message(%{"error" => %{"message" => msg}}) when is_binary(msg), do: msg
  defp extract_error_message(%{"message" => msg}) when is_binary(msg), do: msg
  defp extract_error_message(body) when is_binary(body), do: String.slice(body, 0, 240)
  defp extract_error_message(body), do: inspect(body)

  ## Normalization & guardrails

  defp normalize_brief(payload, article, locale, status, published_on) do
    title =
      payload
      |> get_string("title", article.title)
      |> String.slice(0, 140)

    summary =
      payload
      |> get_string("summary", article.summary || article.title)
      |> String.slice(0, 480)

    bullets =
      payload
      |> Map.get("bullets", [])
      |> List.wrap()
      |> Enum.map(&clean_line/1)
      |> Enum.reject(&(&1 == ""))
      |> Enum.take(5)

    why_matters =
      payload
      |> get_string("why_matters", "")
      |> String.slice(0, 2800)

    level =
      case get_string(payload, "level", "B1") do
        val when val in ["A2", "B1", "B2"] -> val
        _ -> "B1"
      end

    read_seconds =
      case Map.get(payload, "read_seconds") do
        n when is_integer(n) -> min(max(n, 60), 180)
        _ -> 90
      end

    glossary_terms =
      payload
      |> Map.get("glossary_terms", [])
      |> List.wrap()
      |> Enum.flat_map(&normalize_glossary_term/1)
      |> Enum.take(4)

    category =
      if article.source.category in News.categories(), do: article.source.category, else: "World"

    if title == "" or summary == "" or bullets == [] or why_matters == "" do
      {:error, :incomplete_brief}
    else
      {:ok,
       %{
         attrs: %{
           title: title,
           summary: summary,
           bullets: bullets,
           why_matters: why_matters,
           category: category,
           level: level,
           read_seconds: read_seconds,
           locale: locale,
           source_name: article.source.name,
           source_url: article.url,
           published_on: published_on,
           status: status
         },
         glossary_terms: glossary_terms
       }}
    end
  end

  defp normalize_glossary_term(%{"term" => term, "definition" => definition}) do
    term = clean_line(term) |> String.slice(0, 80)
    definition = clean_line(definition) |> String.slice(0, 280)

    if term == "" or definition == "" do
      []
    else
      [%{"term" => term, "definition" => definition}]
    end
  end

  defp normalize_glossary_term(_), do: []

  defp get_string(map, key, fallback) do
    case Map.get(map, key) do
      val when is_binary(val) ->
        case clean_line(val) do
          "" -> clean_line(fallback)
          trimmed -> trimmed
        end

      _ ->
        clean_line(fallback)
    end
  end

  defp clean_line(nil), do: ""

  defp clean_line(val) do
    val
    |> to_string()
    |> String.replace(~r/\s+/u, " ")
    |> String.trim()
  end

  ## Prompts

  defp system_prompt("th") do
    """
    คุณคือบรรณาธิการข่าวของ One Topic ซึ่งเขียน "บรีฟข่าว 90 วินาที" วันละหนึ่งเรื่องด้วยภาษาไทยที่อ่านง่าย กระชับ และเป็นกลาง
    กฎสำคัญ:
    - ใช้เฉพาะข้อเท็จจริงจากพาดหัวและสรุปข่าวที่ให้มา ห้ามแต่งชื่อ ตัวเลข หรือเหตุการณ์เพิ่มเอง
    - เขียนสรุปใหม่ด้วยภาษาไทยที่ชัดเจน เป็นธรรมชาติ ประโยคสั้น อ่านสบายตา ไม่คัดลอกต้นฉบับตรง ๆ
    - ตอบกลับเป็น JSON object เท่านั้น ไม่มีข้อความอื่นนอก JSON
    """
  end

  defp system_prompt(_en) do
    """
    You are the editor of One Topic, writing a calm 90-second daily news brief in clear, simple English (A2-B1 level).
    Rules:
    - Rely strictly on the facts in the supplied headline and publisher summary. Never invent names, numbers, quotes, or dates.
    - Write in your own words with short sentences and common vocabulary. Never copy the source verbatim.
    - Respond with a single JSON object only, with no prose outside the JSON.
    """
  end

  defp single_article_prompt(article, locale) do
    language_instruction =
      if locale == "th",
        do:
          "Write all fields (title, summary, bullets, why_matters, glossary_terms) in clear, natural Thai.",
        else:
          "Write all fields (title, summary, bullets, why_matters, glossary_terms) in simple, clear English."

    """
    Turn this real news item into one 90-second One Topic brief.
    #{language_instruction}

    Source: #{article.source.name} (#{article.source.category})
    Headline: #{article.title}
    Summary: #{article.summary || "(no extra summary)"}

    Return strictly this JSON structure:
    {
      "title": "clear headline under 100 characters",
      "summary": "1-2 short sentences summarizing what happened",
      "bullets": ["short factual point 1", "short factual point 2", "short factual point 3"],
      "why_matters": "2-3 short sentences explaining why this matters to everyday readers",
      "level": "B1",
      "read_seconds": 90,
      "glossary_terms": [
        {"term": "important or tricky term", "definition": "plain 1-sentence explanation"}
      ]
    }
    Include 2 to 3 helpful glossary_terms.
    """
  end

  defp pick_story_prompt(articles, locale) do
    language_instruction =
      if locale == "th",
        do:
          "Write all fields (title, summary, bullets, why_matters, glossary_terms) in clear, natural Thai.",
        else:
          "Write all fields (title, summary, bullets, why_matters, glossary_terms) in simple, clear English."

    list =
      Enum.map_join(articles, "\n", fn a ->
        summary = a.summary |> to_string() |> String.slice(0, 260)
        "- id=#{a.id} | [#{a.source.category}] #{a.source.name}: #{a.title} — #{summary}"
      end)

    """
    Pick the SINGLE most important, broadly meaningful news story of the day from the real headlines below
    (prefer significant world, economy, policy, technology, science, or major cybersecurity developments over minor sports/celebrity items),
    and turn that chosen story into one 90-second One Topic brief.

    #{language_instruction}

    Headlines:
    #{list}

    Return strictly this JSON structure:
    {
      "article_id": 123,
      "title": "clear headline under 100 characters",
      "summary": "1-2 short sentences summarizing what happened",
      "bullets": ["short factual point 1", "short factual point 2", "short factual point 3"],
      "why_matters": "2-3 short sentences explaining why this matters to everyday readers",
      "level": "B1",
      "read_seconds": 90,
      "glossary_terms": [
        {"term": "important or tricky term", "definition": "plain 1-sentence explanation"}
      ]
    }
    Set "article_id" to the exact integer id from the list above. Include 2 to 3 helpful glossary_terms.
    """
  end

  defp maybe_put_max_tokens(body, nil), do: body
  defp maybe_put_max_tokens(body, n) when is_integer(n), do: Map.put(body, "max_tokens", n)

  defp generate_session_id do
    "one-topic-" <> Ecto.UUID.generate()
  end

  defp resolve_api_key(opts, db_setting \\ nil) do
    if Keyword.has_key?(opts, :api_key) do
      Keyword.get(opts, :api_key)
    else
      db_setting = db_setting || fetch_db_setting()

      cond do
        present?(db_setting && db_setting.api_key) -> db_setting.api_key
        present?(env_api_key()) -> env_api_key()
        true -> nil
      end
    end
  end

  defp resolve_base_url(opts, db_setting) do
    case Keyword.get(opts, :base_url) do
      val when is_binary(val) and val != "" ->
        val

      _ ->
        db_setting = db_setting || fetch_db_setting()

        non_blank(db_setting && db_setting.base_url) ||
          non_blank(config(:base_url, nil)) ||
          @default_base_url
    end
  end

  defp resolve_model(opts, db_setting \\ nil) do
    case Keyword.get(opts, :model) do
      val when is_binary(val) and val != "" ->
        val

      _ ->
        db_setting = db_setting || fetch_db_setting()

        non_blank(db_setting && db_setting.model) ||
          non_blank(config(:model, nil)) ||
          @default_model
    end
  end

  defp env_api_key do
    non_blank(config(:api_key, nil)) ||
      non_blank(System.get_env("OPENCODE_API_KEY")) ||
      non_blank(System.get_env("OPENCODE_GO_API_KEY"))
  end

  defp fetch_db_setting do
    News.get_ai_setting()
  rescue
    _ -> nil
  end

  defp present?(val) when is_binary(val), do: String.trim(val) != ""
  defp present?(_), do: false

  defp non_blank(val) when is_binary(val) do
    case String.trim(val) do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp non_blank(_), do: nil

  defp config(key, default) do
    :one_topic
    |> Application.get_env(:ai_brief, [])
    |> Keyword.get(key, default)
  end
end
