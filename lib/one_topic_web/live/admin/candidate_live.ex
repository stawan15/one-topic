defmodule OneTopicWeb.Admin.CandidateLive do
  use OneTopicWeb, :live_view

  alias OneTopic.News
  alias OneTopic.News.Fetcher
  alias OneTopicWeb.Locale

  @impl true
  def mount(_params, session, socket) do
    locale = Locale.from_session(session)
    source_count = Enum.count(News.list_active_sources(), &(&1.locale == locale))

    {:ok,
     socket
     |> assign(:locale, locale)
     |> assign(:page_title, "Admin · Candidates")
     |> assign(:page_description, "Recent headlines from the RSS sources.")
     |> assign(:active, :admin)
     |> assign(:source_count, source_count)
     |> stream(:articles, News.list_candidate_articles(locale))}
  end

  @impl true
  def handle_event("fetch", _params, socket) do
    result = Fetcher.fetch_all()
    articles = News.list_candidate_articles(socket.assigns.locale)

    message =
      "Fetched #{result.fetched} headlines from #{result.sources} sources." <>
        if(result.errors == [],
          do: "",
          else: " #{length(result.errors)} source(s) failed."
        )

    {:noreply,
     socket
     |> stream(:articles, articles, reset: true)
     |> put_flash(:info, message)}
  end

  def handle_event("ignore", %{"id" => id}, socket) do
    article = News.get_article!(id)

    case News.ignore_article(article) do
      {:ok, article} ->
        {:noreply,
         socket
         |> stream_delete(:articles, article)
         |> put_flash(:info, "Ignored: #{article.title}")}

      {:error, _changeset} ->
        {:noreply, put_flash(socket, :error, "Could not ignore this headline.")}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} active={@active} locale={@locale}>
      <div class="flex flex-wrap items-end justify-between gap-4">
        <div>
          <p class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">Admin</p>
          <h1 class="mt-2 font-serif text-4xl font-semibold tracking-tight text-ink">
            Candidate headlines
          </h1>
          <p class="mt-2 max-w-2xl text-sm leading-6 text-muted">
            Recent {if @locale == "th", do: "Thai", else: "English"} headlines from {@source_count} public RSS sources. Pick one, then write the brief. The site never
            copies the full article.
          </p>
        </div>

        <div class="flex flex-wrap gap-2">
          <.link
            navigate={~p"/admin"}
            class="inline-flex items-center gap-2 rounded-full border border-line bg-white/70 px-4 py-2.5 text-sm font-semibold text-ink transition hover:border-accent/40 hover:bg-white"
          >
            <.icon name="hero-arrow-left" class="size-4" /> Topics
          </.link>
          <button
            type="button"
            phx-click="fetch"
            class="inline-flex items-center gap-2 rounded-full bg-ink px-4 py-2.5 text-sm font-semibold text-paper transition hover:bg-accent phx-click-loading:opacity-60"
          >
            <.icon name="hero-arrow-path" class="size-4 phx-click-loading:animate-spin" />
            Fetch latest news
          </button>
        </div>
      </div>

      <div id="candidate-articles" phx-update="stream" class="mt-8 grid gap-3">
        <div
          :for={{id, article} <- @streams.articles}
          id={id}
          class="rounded-3xl border border-line bg-white/55 p-5 sm:p-6"
        >
          <div class="flex flex-wrap items-center gap-x-3 gap-y-1 text-[11px] font-semibold uppercase tracking-[0.16em] text-muted">
            <span class="text-accent">{article.source.name}</span>
            <span class="size-1 rounded-full bg-line"></span>
            <span>{article.source.category}</span>
            <span class="size-1 rounded-full bg-line"></span>
            <span>Fetched {relative_time(article.fetched_at)}</span>
          </div>

          <h2 class="mt-2 font-serif text-2xl font-semibold leading-snug text-ink">
            {article.title}
          </h2>

          <p :if={article.summary != ""} class="mt-2 line-clamp-3 text-sm leading-6 text-muted">
            {article.summary}
          </p>

          <div class="mt-4 flex flex-wrap items-center gap-2">
            <.link
              navigate={~p"/admin/topics/new?#{[article_id: article.id]}"}
              class="inline-flex items-center gap-2 rounded-full bg-ink px-4 py-2 text-xs font-semibold text-paper transition hover:bg-accent"
            >
              Use this story <.icon name="hero-arrow-right" class="size-3.5" />
            </.link>
            <a
              href={article.url}
              target="_blank"
              rel="noopener noreferrer"
              class="inline-flex items-center gap-2 rounded-full border border-line bg-white/70 px-4 py-2 text-xs font-semibold text-ink transition hover:border-accent/40 hover:bg-white"
            >
              Open original <.icon name="hero-arrow-up-right" class="size-3.5" />
            </a>
            <button
              type="button"
              phx-click="ignore"
              phx-value-id={article.id}
              class="rounded-full px-4 py-2 text-xs font-semibold text-muted transition hover:bg-red-50 hover:text-red-700"
            >
              Ignore
            </button>
          </div>
        </div>

        <div
          id="candidate-articles-empty"
          class="hidden rounded-3xl border border-dashed border-line p-8 text-center text-muted only:block"
        >
          No candidates yet. Press "Fetch latest news" to pull the morning headlines.
        </div>
      </div>
    </Layouts.app>
    """
  end

  defp relative_time(nil), do: "just now"

  defp relative_time(%DateTime{} = datetime) do
    minutes = DateTime.diff(DateTime.utc_now(), datetime, :minute)

    cond do
      minutes < 1 -> "just now"
      minutes < 60 -> "#{minutes} min ago"
      minutes < 1_440 -> "#{div(minutes, 60)} hr ago"
      true -> "#{div(minutes, 1_440)} days ago"
    end
  end
end
