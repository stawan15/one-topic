defmodule OneTopicWeb.Admin.TopicFormLive do
  use OneTopicWeb, :live_view

  alias OneTopic.News
  alias OneTopic.News.Topic
  alias OneTopicWeb.Locale

  @impl true
  def mount(_params, session, socket) do
    locale = Locale.from_session(session)
    topic = new_topic(locale)

    {:ok,
     socket
     |> assign(:locale, locale)
     |> assign(:page_title, "Admin · New topic")
     |> assign(:page_description, "Write a new daily brief.")
     |> assign(:active, :admin)
     |> assign(:topic, topic)
     |> assign(:form, initial_form(topic))}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    topic = load_topic(params, socket.assigns.locale)
    title = if topic.id, do: "Admin · Edit topic", else: "Admin · New topic"

    {:noreply,
     socket
     |> assign(:page_title, title)
     |> assign(:topic, topic)
     |> assign(:form, initial_form(topic))}
  end

  @impl true
  def handle_event("validate", %{"topic" => params}, socket) do
    changeset = News.change_topic(socket.assigns.topic, params)

    {:noreply, assign(socket, :form, to_form(changeset, action: :validate))}
  end

  @impl true
  def handle_event("save", %{"topic" => params}, socket) do
    glossary_terms = parse_glossary(params["glossary_text"])

    case News.save_topic(socket.assigns.topic, params, glossary_terms) do
      {:ok, topic} ->
        News.mark_article_used_by_url(topic.source_url)

        {:noreply,
         socket
         |> put_flash(:info, "Saved: #{topic.title}")
         |> push_navigate(to: ~p"/admin")}

      {:error, changeset} ->
        action = if socket.assigns.topic.id, do: :update, else: :insert

        {:noreply, assign(socket, :form, to_form(changeset, action: action))}
    end
  end

  defp load_topic(%{"id" => id}, _locale), do: News.get_topic!(id)

  defp load_topic(%{"article_id" => article_id}, locale) do
    article = News.get_article!(article_id)

    %Topic{
      title: String.slice(article.title, 0, 140),
      summary: String.slice(article.summary || "", 0, 480),
      bullets: [],
      why_matters: "",
      category: article.source.category,
      level: "B1",
      read_seconds: 90,
      locale: Locale.normalize(article.source.locale || locale),
      source_name: article.source.name,
      source_url: article.url,
      published_on: Date.utc_today(),
      status: :draft
    }
  end

  defp load_topic(_params, locale), do: new_topic(locale)

  defp new_topic(locale) do
    %Topic{
      published_on: Date.utc_today(),
      read_seconds: 90,
      level: "B1",
      locale: locale,
      status: :draft,
      bullets: []
    }
  end

  defp initial_form(topic) do
    changeset =
      topic
      |> Ecto.Changeset.change(%{
        bullets_text: Enum.join(topic.bullets || [], "\n"),
        glossary_text: glossary_to_text(topic.glossary_terms)
      })
      |> Map.put(:action, :ignore)

    to_form(changeset)
  end

  defp glossary_to_text(%Ecto.Association.NotLoaded{}), do: ""

  defp glossary_to_text(terms) when is_list(terms) do
    Enum.map_join(terms, "\n", &"#{&1.term} = #{&1.definition}")
  end

  defp glossary_to_text(_), do: ""

  defp parse_glossary(text) do
    text
    |> to_string()
    |> String.split(~r/\r?\n/)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.flat_map(fn line ->
      case String.split(line, "=", parts: 2) do
        [term, definition] ->
          term = String.trim(term)
          definition = String.trim(definition)

          if term == "" or definition == "" do
            []
          else
            [%{"term" => term, "definition" => definition}]
          end

        _ ->
          []
      end
    end)
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} active={@active} locale={@locale}>
      <div class="mx-auto max-w-3xl">
        <div class="flex flex-wrap items-start justify-between gap-4">
          <div>
            <p class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">Admin</p>
            <h1 class="mt-2 font-serif text-4xl font-semibold tracking-tight text-ink">
              {if @topic.id, do: "Edit topic", else: "New topic"}
            </h1>
            <p class="mt-2 text-sm leading-6 text-muted">
              Write short sentences. Aim for 3 bullets, a short "why it matters", and 2–4 words
              to know.
            </p>
          </div>
          <.link
            navigate={~p"/admin"}
            class="inline-flex items-center gap-2 rounded-full border border-line bg-surface px-4 py-2.5 text-sm font-semibold text-ink transition hover:border-accent/40 hover:bg-paper-deep"
          >
            <.icon name="hero-arrow-left" class="size-4" /> Topics
          </.link>
        </div>

        <.form
          for={@form}
          id="topic-form"
          phx-change="validate"
          phx-submit="save"
          class="mt-8 rounded-3xl border border-line bg-surface p-5 sm:p-8"
        >
          <.input
            field={@form[:title]}
            type="text"
            label="Title"
            placeholder="A clear, short headline"
            maxlength="140"
            required
          />

          <.input
            field={@form[:slug]}
            type="text"
            label="Slug (optional)"
            placeholder="Generated from the title if left blank"
          />

          <.input
            field={@form[:summary]}
            type="textarea"
            label="One-sentence summary"
            placeholder="What happened, in one clear sentence."
            rows="3"
            maxlength="500"
            required
          />

          <.input
            field={@form[:bullets_text]}
            type="textarea"
            label="What happened — one bullet per line"
            placeholder="European leaders agreed on a new law for AI companies.\nThe rules start in 2027.\nCompanies that break the rules can be fined."
            rows="6"
          />

          <.input
            field={@form[:why_matters]}
            type="textarea"
            label="Why it matters"
            placeholder="Explain the impact in 2–3 short sentences."
            rows="5"
          />

          <.input
            field={@form[:glossary_text]}
            type="textarea"
            label="Words to know — one per line, term = definition"
            placeholder="regulation = a rule made by the government\nfine = money you must pay for breaking a rule"
            rows="4"
          />

          <div class="grid gap-x-4 sm:grid-cols-2">
            <.input
              field={@form[:category]}
              type="select"
              label="Category"
              options={News.categories()}
            />
            <.input
              field={@form[:level]}
              type="select"
              label="English level"
              options={News.levels()}
            />
            <.input
              field={@form[:locale]}
              type="select"
              label="Language"
              options={[English: "en", Thai: "th"]}
            />
            <.input
              field={@form[:read_seconds]}
              type="number"
              label="Read time (seconds)"
              min="30"
              max="600"
              step="10"
            />
            <.input field={@form[:published_on]} type="date" label="Publish date" />
            <.input
              field={@form[:status]}
              type="select"
              label="Status"
              options={[Draft: :draft, Published: :published]}
            />
          </div>

          <div class="grid gap-x-4 sm:grid-cols-2">
            <.input
              field={@form[:source_name]}
              type="text"
              label="Source name"
              placeholder="Reuters"
            />
            <.input
              field={@form[:source_url]}
              type="url"
              label="Source URL"
              placeholder="https://..."
            />
          </div>

          <p class="text-xs leading-5 text-muted">
            Write your own summary and link to the original. Never copy the full article.
          </p>

          <div class="mt-6 flex flex-wrap items-center gap-3">
            <.button type="submit">
              Save topic <.icon name="hero-check" class="size-4" />
            </.button>
            <.link
              navigate={~p"/admin"}
              class="rounded-full px-4 py-2.5 text-sm font-semibold text-muted transition hover:bg-paper-deep hover:text-ink"
            >
              Cancel
            </.link>
            <.link
              :if={@topic.id && @topic.status == :published}
              navigate={~p"/topics/#{@topic.slug}"}
              class="ml-auto inline-flex items-center gap-2 text-sm font-semibold text-muted transition hover:text-ink"
            >
              View published page <.icon name="hero-arrow-up-right" class="size-3.5" />
            </.link>
          </div>
        </.form>
      </div>
    </Layouts.app>
    """
  end
end
