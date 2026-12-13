defmodule OneTopicWeb.NewsLive do
  use OneTopicWeb, :live_view

  alias OneTopic.News
  alias OneTopic.News.Images
  alias OneTopicWeb.Locale

  @filters ~w(all th en cyber)
  @take 36

  @impl true
  def mount(_params, session, socket) do
    locale = Locale.from_session(session)
    articles = News.list_recent_articles(:all, @take)

    {:ok,
     socket
     |> assign(:locale, locale)
     |> assign(:page_title, t(locale, :nav_news))
     |> assign(:page_description, t(locale, :news_intro))
     |> assign(:active, :news)
     |> assign(:filter, "all")
     |> assign(:articles, articles)
     |> assign(:count, length(articles))
     |> assign(:index, 0)
     |> maybe_fetch_images(articles)}
  end

  @impl true
  def handle_event("filter", %{"filter" => filter}, socket) when filter in @filters do
    articles = News.list_recent_articles(filter, @take)

    {:noreply,
     socket
     |> assign(:filter, filter)
     |> assign(:articles, articles)
     |> assign(:count, length(articles))
     |> assign(:index, 0)
     |> maybe_fetch_images(articles)}
  end

  def handle_event("filter", _params, socket), do: {:noreply, socket}

  @impl true
  def handle_event("next", _params, socket) do
    count = socket.assigns.count

    if count == 0 do
      {:noreply, socket}
    else
      {:noreply, assign(socket, :index, rem(socket.assigns.index + 1, count))}
    end
  end

  def handle_event("prev", _params, socket) do
    count = socket.assigns.count

    if count == 0 do
      {:noreply, socket}
    else
      {:noreply, assign(socket, :index, rem(socket.assigns.index - 1 + count, count))}
    end
  end

  def handle_event("open", %{"key" => key}, socket) do
    with {id, ""} <- Integer.parse(to_string(key)),
         %{} = article <- Enum.find(socket.assigns.articles, &(&1.id == id)),
         true <- String.starts_with?(article.url, ["http://", "https://"]) do
      {:noreply, redirect(socket, external: article.url)}
    else
      _ -> {:noreply, socket}
    end
  end

  @impl true
  def handle_async(:images, {:ok, _count}, socket) do
    articles = News.list_recent_articles(socket.assigns.filter, @take)
    count = length(articles)
    index = if count == 0, do: 0, else: min(socket.assigns.index, count - 1)

    {:noreply,
     socket
     |> assign(:articles, articles)
     |> assign(:count, count)
     |> assign(:index, index)}
  end

  def handle_async(:images, _result, socket), do: {:noreply, socket}

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} active={@active} locale={@locale}>
      <div class="mx-auto max-w-lg">
        <header class="text-center animate-rise">
          <p class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">
            {t(@locale, :nav_news)}
          </p>
          <h1 class="mt-3 text-balance font-serif text-3xl font-semibold tracking-tight text-ink sm:text-4xl">
            {t(@locale, :news_heading)}
          </h1>
          <p class="mx-auto mt-3 hidden max-w-md text-sm leading-6 text-muted sm:block sm:text-base">
            {t(@locale, :news_intro)}
          </p>
        </header>

        <div class="mt-5 flex flex-wrap justify-center gap-2">
          <button
            :for={{value, label} <- filter_options(@locale)}
            type="button"
            phx-click="filter"
            phx-value-filter={value}
            aria-pressed={to_string(@filter == value)}
            class={[
              "rounded-full px-3.5 py-1.5 text-xs font-semibold transition",
              if(@filter == value,
                do: "bg-ink text-paper",
                else:
                  "border border-line bg-white/60 text-muted hover:border-accent/40 hover:text-ink"
              )
            ]}
          >
            {label}
          </button>
        </div>

        <%= if @count == 0 do %>
          <div class="mt-8 rounded-3xl border border-dashed border-line bg-white/45 p-8 text-center sm:p-10">
            <p class="text-lg font-semibold text-ink">{t(@locale, :news_empty)}</p>
            <.link
              navigate={~p"/swipe"}
              class="mt-5 inline-flex items-center gap-2 rounded-full bg-ink px-5 py-2.5 text-sm font-semibold text-paper transition hover:bg-accent"
            >
              {t(@locale, :news_brief_link)} <.icon name="hero-arrow-right" class="size-4" />
            </.link>
          </div>
        <% else %>
          <div class="mt-4 flex items-center justify-between gap-3 text-xs font-semibold text-muted">
            <span>
              {t(@locale, :swipe_progress, %{current: @index + 1, total: @count})}
            </span>
            <span class="hidden sm:inline">{t(@locale, :news_open_hint)}</span>
          </div>

          <div class="mt-2 h-1 overflow-hidden rounded-full bg-line" aria-hidden="true">
            <div
              class="h-full rounded-full bg-accent transition-all"
              style={"width: #{((@index + 1) / @count) * 100}%"}
            >
            </div>
          </div>

          <div
            id="news-deck"
            phx-hook="SwipeDeck"
            class="relative mx-auto mt-5 h-[clamp(400px,calc(100dvh-26rem),560px)] w-full select-none"
          >
            <div
              :for={{article, offset} <- deck(@articles, @index)}
              id={"news-card-#{offset}"}
              data-card
              data-offset={offset}
              data-top={to_string(offset == 0)}
              data-open-key={article.id}
              aria-hidden={to_string(offset != 0)}
              style={
                "--stack-y: #{offset * 14}px; --stack-scale: #{1 - offset * 0.035}; --stack-opacity: #{1 - offset * 0.18};"
              }
              class="swipe-card flex flex-col overflow-hidden rounded-[2rem] border border-line bg-white/90 p-4 shadow-[0_24px_60px_-38px_rgba(30,27,22,0.45)] backdrop-blur sm:p-5"
            >
              <div class="-mx-4 -mt-4 mb-3 h-36 overflow-hidden bg-paper-deep sm:-mx-5 sm:-mt-5">
                <img
                  :if={article.image_url}
                  data-news-image
                  src={article.image_url}
                  alt=""
                  loading="lazy"
                  decoding="async"
                  class="h-full w-full object-cover"
                />
                <div
                  data-image-fallback
                  class={[
                    "flex h-full w-full items-center justify-center bg-gradient-to-br from-paper-deep via-accent-soft/60 to-paper",
                    if(article.image_url, do: "hidden")
                  ]}
                >
                  <.icon name="hero-newspaper" class="size-10 text-accent/40" />
                </div>
              </div>

              <div class="flex flex-wrap items-center gap-x-2.5 gap-y-1 text-[11px] font-semibold uppercase tracking-[0.14em] text-muted">
                <span class="text-accent">{article.source.name}</span>
                <span class="size-1 rounded-full bg-line"></span>
                <span>{Locale.category(@locale, article.source.category)}</span>
                <span class="size-1 rounded-full bg-line"></span>
                <span>{relative_time(@locale, article.published_at || article.fetched_at)}</span>
                <span class="rounded-full bg-paper-deep px-2 py-0.5">
                  {if article.source.locale == "th", do: "ไทย", else: "EN"}
                </span>
              </div>

              <h2 class="mt-3 line-clamp-2 font-serif text-2xl font-semibold leading-tight tracking-tight text-ink sm:text-3xl">
                {article.title}
              </h2>

              <p class="mt-2 line-clamp-2 text-sm leading-6 text-muted sm:text-base sm:leading-7">
                {article.summary}
              </p>

              <div class="mt-auto flex items-center justify-between gap-3 border-t border-line/80 pt-3 text-sm">
                <span class="min-w-0 truncate text-xs font-medium text-muted">
                  {t(@locale, :news_source)}: {article.source.name}
                </span>
                <a
                  href={article.url}
                  target="_blank"
                  rel="noopener noreferrer"
                  class="inline-flex shrink-0 items-center gap-1 font-semibold text-ink underline decoration-accent/40 underline-offset-4 transition hover:decoration-accent"
                >
                  {t(@locale, :news_read_original)}
                  <.icon name="hero-arrow-up-right" class="size-3.5" />
                </a>
              </div>
            </div>
          </div>

          <div class="mt-6 grid grid-cols-3 items-center gap-2 sm:gap-3">
            <button
              type="button"
              phx-click="prev"
              aria-label={t(@locale, :swipe_prev)}
              class="inline-flex items-center justify-center gap-2 rounded-full border border-line bg-white/70 px-3 py-3 text-sm font-semibold text-ink transition hover:border-accent/40 hover:bg-white"
            >
              <.icon name="hero-arrow-left" class="size-4" />
              <span class="hidden sm:inline">{t(@locale, :swipe_prev)}</span>
            </button>

            <a
              href={Enum.at(@articles, @index).url}
              target="_blank"
              rel="noopener noreferrer"
              class="inline-flex items-center justify-center gap-2 rounded-full bg-ink px-3 py-3 text-sm font-semibold text-paper transition hover:bg-accent"
            >
              {t(@locale, :news_read_original)}
              <.icon name="hero-arrow-up-right" class="size-4" />
            </a>

            <button
              type="button"
              phx-click="next"
              aria-label={t(@locale, :swipe_next)}
              class="inline-flex items-center justify-center gap-2 rounded-full border border-line bg-white/70 px-3 py-3 text-sm font-semibold text-ink transition hover:border-accent/40 hover:bg-white"
            >
              <span class="hidden sm:inline">{t(@locale, :swipe_next)}</span>
              <.icon name="hero-arrow-right" class="size-4" />
            </button>
          </div>

          <p class="mt-4 flex flex-wrap items-center justify-center gap-x-5 gap-y-1 text-[11px] font-medium text-muted">
            <span>← {t(@locale, :swipe_left_hint)}</span>
            <span>{t(@locale, :swipe_right_hint)} →</span>
          </p>

          <div class="mt-5 text-center">
            <.link
              navigate={~p"/swipe"}
              class="inline-flex items-center gap-1 text-xs font-semibold text-muted transition hover:text-ink"
            >
              {t(@locale, :news_brief_link)}
              <.icon name="hero-arrow-right" class="size-3.5" />
            </.link>
          </div>
        <% end %>
      </div>
    </Layouts.app>
    """
  end

  defp maybe_fetch_images(socket, articles) do
    if Application.get_env(:one_topic, :news_images_async, true) do
      missing =
        articles
        |> Enum.filter(&Images.needs_fetch?/1)
        |> Enum.take(6)

      if missing == [] do
        socket
      else
        start_async(socket, :images, fn -> Images.fetch_and_cache(missing) end)
      end
    else
      socket
    end
  end

  defp filter_options(locale) do
    [
      {"all", t(locale, :news_filter_all)},
      {"th", t(locale, :news_filter_th)},
      {"en", t(locale, :news_filter_en)},
      {"cyber", t(locale, :news_filter_cyber)}
    ]
  end

  defp deck(articles, index) do
    count = length(articles)
    depth = min(3, count)

    for offset <- 0..(depth - 1) do
      {Enum.at(articles, rem(index + offset, count)), offset}
    end
  end

  defp relative_time(_locale, nil), do: ""

  defp relative_time(locale, %DateTime{} = datetime) do
    minutes = DateTime.diff(DateTime.utc_now(), datetime, :minute)

    cond do
      minutes < 1 -> t(locale, :time_just_now)
      minutes < 60 -> t(locale, :time_minutes_ago, %{count: minutes})
      minutes < 1_440 -> t(locale, :time_hours_ago, %{count: div(minutes, 60)})
      true -> t(locale, :time_days_ago, %{count: div(minutes, 1_440)})
    end
  end
end
