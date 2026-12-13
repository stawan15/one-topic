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
      <div class="mx-auto max-w-[460px] lg:grid lg:max-w-4xl lg:grid-cols-[minmax(0,460px)_minmax(0,1fr)] lg:items-start lg:gap-12">
        <div>
          <%!-- Compact single-row editorial header --%>
          <header class="flex items-baseline justify-between gap-3">
            <h1 class="font-display text-[24px] font-semibold leading-snug text-ink sm:text-[28px]">
              {t(@locale, :news_heading)}
            </h1>
            <span
              :if={@count > 0}
              lang="en"
              class="mono-num shrink-0 text-xs font-medium text-muted"
            >
              {format_counter(@index + 1, @count)}
            </span>
          </header>

          <%!-- Clean filter row --%>
          <div
            class="mt-3 flex flex-wrap items-center gap-1.5"
            role="group"
            aria-label="Filter headlines"
          >
            <button
              :for={{value, label, dot_color} <- filter_options(@locale)}
              type="button"
              phx-click="filter"
              phx-value-filter={value}
              aria-pressed={to_string(@filter == value)}
              class={[
                "inline-flex min-h-[38px] items-center gap-1.5 rounded-full border px-3.5 text-[13px] font-medium transition",
                chip_classes(@filter == value, value)
              ]}
            >
              <span
                :if={dot_color}
                class="size-1.5 shrink-0 rounded-full"
                style={"background-color: #{chip_dot_color(@filter == value, value, dot_color)}"}
                aria-hidden="true"
              >
              </span>
              <span>{label}</span>
            </button>
          </div>

          <%= if @count == 0 do %>
            <div class="mt-6 rounded-[20px] border border-line bg-surface p-6 text-center sm:p-8">
              <img
                src={desk_art(@filter)}
                alt=""
                class="news-vignette mx-auto h-40 w-auto object-contain"
                width="280"
                height="160"
              />
              <p class="mt-4 font-display text-xl font-semibold text-ink">
                {t(@locale, :news_empty)}
              </p>
              <.link
                navigate={~p"/brief"}
                class="mt-5 inline-flex min-h-11 items-center gap-2 rounded-full border border-card-strong bg-ink px-5 text-sm font-semibold text-paper btn-press hover:bg-signal hover:text-on-signal hover:border-signal"
              >
                {t(@locale, :news_brief_link)} <.icon name="hero-arrow-right" class="size-4" />
              </.link>
            </div>
          <% else %>
            <%!-- 2px hairline progress rule --%>
            <div class="mt-3 h-[2px] overflow-hidden bg-line/80" aria-hidden="true">
              <div
                class={[
                  "h-full transition-all duration-200",
                  if(@filter == "cyber", do: "bg-mint-ink", else: "bg-signal")
                ]}
                style={"width: #{((@index + 1) / @count) * 100}%"}
              >
              </div>
            </div>

            <%!-- Stacked 3-deep newspaper dispatch deck (fits cleanly above mobile dock) --%>
            <div
              id="news-deck"
              phx-hook="SwipeDeck"
              class="relative mx-auto mt-4 h-[clamp(378px,calc(100dvh-19.5rem),495px)] w-full select-none"
            >
              <div
                :for={{article, offset} <- deck(@articles, @index)}
                id={"news-card-#{offset}"}
                data-card
                data-offset={offset}
                data-top={to_string(offset == 0)}
                data-open-key={article.id}
                aria-hidden={to_string(offset != 0)}
                style={stack_style(offset)}
                class={[
                  "swipe-card flex flex-col overflow-hidden rounded-[20px] border",
                  card_surface_classes(offset)
                ]}
              >
                <%!-- Drag rubber stamps (visible only while actively swiping) --%>
                <div
                  data-stamp="next"
                  lang="en"
                  aria-hidden="true"
                  class="riso-stamp swipe-stamp absolute right-4 top-4 z-30 border-signal bg-surface/95 text-xs text-signal"
                >
                  NEXT
                </div>
                <div
                  data-stamp="prev"
                  lang="en"
                  aria-hidden="true"
                  class="riso-stamp swipe-stamp absolute left-4 top-4 z-30 border-ink bg-mint text-xs text-mint-ink"
                >
                  BACK
                </div>

                <%!-- Top 44% publisher photo OR character editorial ink illustration --%>
                <div class="relative h-[44%] w-full shrink-0 overflow-hidden border-b border-line bg-paper">
                  <img
                    :if={article.image_url}
                    id={"news-image-#{offset}-#{article.id}"}
                    data-news-image
                    src={article.image_url}
                    alt=""
                    loading="eager"
                    decoding="async"
                    class="riso-photo h-full w-full object-cover"
                  />
                  <div
                    id={"news-fallback-#{offset}-#{article.id}"}
                    data-image-fallback
                    class={[
                      "flex h-full w-full items-center justify-center bg-paper p-2",
                      if(article.image_url, do: "hidden")
                    ]}
                  >
                    <img
                      src={Locale.category_art(article.source.category)}
                      alt=""
                      class="news-vignette-frame h-full w-full object-contain"
                      loading="lazy"
                    />
                  </div>

                  <%= if article.source.category == "Cyber" do %>
                    <span class="absolute bottom-0 left-0 z-10 inline-flex items-center gap-1.5 rounded-tr-lg bg-mint px-2.5 py-1 text-[11px] font-semibold text-mint-ink">
                      <span class="size-1.5 rounded-full bg-mint-ink" aria-hidden="true"></span>
                      {Locale.category(@locale, article.source.category)}
                    </span>
                  <% end %>

                  <span
                    lang="en"
                    class="mono-num absolute right-2.5 top-2.5 z-10 rounded bg-[#0B0D0C]/80 px-1.5 py-0.5 text-[10px] font-medium tracking-[0.06em] text-[#F2EDE2] backdrop-blur-xs"
                  >
                    {if article.source.locale == "th", do: "TH", else: "EN"}
                  </span>
                </div>

                <%!-- Easy-to-read editorial body --%>
                <div class="flex min-h-0 flex-1 flex-col p-4 sm:p-5">
                  <div class="flex items-center gap-1.5 text-[13px] text-muted">
                    <span
                      class="size-1.5 shrink-0 rounded-full"
                      style={"background-color: #{Locale.category_dot_color(article.source.category)}"}
                      aria-hidden="true"
                    >
                    </span>
                    <span class="truncate font-semibold text-ink-soft">{article.source.name}</span>
                    <span aria-hidden="true">·</span>
                    <span class="shrink-0">
                      {relative_time(@locale, article.published_at || article.fetched_at)}
                    </span>
                  </div>

                  <h2 class="mt-2 line-clamp-3 font-display text-[20px] font-semibold leading-[1.32] text-ink sm:text-[23px]">
                    {article.title}
                  </h2>

                  <p class="mt-2 line-clamp-3 text-[15px] leading-[1.68] text-ink-soft thai-body">
                    {article.summary}
                  </p>

                  <div class="mt-auto flex items-center justify-between pt-3 text-xs text-muted">
                    <span>{t(@locale, :news_open_hint)}</span>
                    <span lang="en" class="mono-num">
                      {format_counter(@index + offset + 1, @count)}
                    </span>
                  </div>
                </div>
              </div>
            </div>

            <%!-- Single control bar --%>
            <div class="mt-6 grid grid-cols-[3rem_1fr_3rem] items-center gap-2.5 sm:grid-cols-[auto_1fr_auto]">
              <button
                type="button"
                phx-click="prev"
                aria-label={t(@locale, :swipe_prev)}
                class="inline-flex min-h-12 items-center justify-center gap-1.5 rounded-full border border-line bg-surface px-3 text-sm font-medium text-ink transition hover:border-ink sm:min-w-[6.25rem] sm:px-4"
              >
                <.icon name="hero-arrow-left" class="size-4" />
                <span class="hidden sm:inline">{t(@locale, :swipe_prev)}</span>
              </button>

              <a
                href={Enum.at(@articles, @index).url}
                target="_blank"
                rel="noopener noreferrer"
                class="inline-flex min-h-12 items-center justify-center gap-2 rounded-full border border-card-strong bg-ink px-5 text-sm font-semibold text-paper btn-press hover:bg-signal hover:text-on-signal hover:border-signal"
              >
                <span class="whitespace-nowrap">{t(@locale, :news_read_original)}</span>
                <.icon name="hero-arrow-up-right" class="size-4 shrink-0" />
              </a>

              <button
                type="button"
                phx-click="next"
                aria-label={t(@locale, :swipe_next)}
                class="inline-flex min-h-12 items-center justify-center gap-1.5 rounded-full border border-line bg-surface px-3 text-sm font-medium text-ink transition hover:border-ink sm:min-w-[6.25rem] sm:px-4"
              >
                <span class="hidden sm:inline">{t(@locale, :swipe_next)}</span>
                <.icon name="hero-arrow-right" class="size-4" />
              </button>
            </div>

            <div class="mt-4 flex items-center justify-between text-xs text-muted lg:hidden">
              <span class="hidden sm:inline">
                ← {t(@locale, :swipe_left_hint)} · {t(@locale, :swipe_right_hint)} →
              </span>
              <.link
                navigate={~p"/brief"}
                class="ml-auto inline-flex items-center gap-1 font-medium text-ink-soft transition hover:text-signal-deep"
              >
                {t(@locale, :news_brief_link)}
                <.icon name="hero-arrow-right" class="size-3.5" />
              </.link>
            </div>
          <% end %>
        </div>

        <%!-- Desktop newspaper desk companion with live filter-matched character art --%>
        <aside class="hidden lg:flex lg:flex-col lg:border-l lg:border-line lg:pl-10 lg:pt-12">
          <p class="meta-mono text-signal-deep">
            {desk_label(@locale, @filter)}
          </p>

          <figure class="mt-4">
            <img
              src={desk_art(@filter)}
              alt=""
              class="news-vignette w-full max-w-[340px]"
              width="560"
              height="315"
            />
          </figure>

          <p class="mt-4 max-w-xs text-[15px] leading-[1.7] text-ink-soft thai-body">
            {t(@locale, :news_intro)}
          </p>

          <div class="mt-6 space-y-2 border-t border-dashed border-line pt-4 text-[13px] text-muted">
            <p>← {t(@locale, :swipe_left_hint)}</p>
            <p>→ {t(@locale, :swipe_right_hint)}</p>
          </div>

          <.link
            navigate={~p"/brief"}
            class="mt-6 inline-flex items-center gap-1.5 text-sm font-semibold text-ink underline decoration-signal underline-offset-4 transition hover:text-signal-deep"
          >
            {t(@locale, :news_brief_link)}
            <.icon name="hero-arrow-right" class="size-4" />
          </.link>
        </aside>
      </div>
    </Layouts.app>
    """
  end

  defp desk_art("cyber"), do: "/images/art/cat-cyber.jpg"
  defp desk_art("en"), do: "/images/art/cat-world.jpg"
  defp desk_art("th"), do: "/images/art/cat-culture.jpg"
  defp desk_art(_), do: "/images/art/editor-desk.jpg"

  defp desk_label(locale, "cyber"), do: t(locale, :cyber_desk_label)
  defp desk_label(locale, "en"), do: t(locale, :news_filter_en)
  defp desk_label(locale, "th"), do: t(locale, :news_filter_th)
  defp desk_label(locale, _), do: t(locale, :newspaper_dispatch)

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
      {"all", t(locale, :news_filter_all), nil},
      {"th", t(locale, :news_filter_th), nil},
      {"en", t(locale, :news_filter_en), nil},
      {"cyber", t(locale, :news_filter_cyber), "#19A974"}
    ]
  end

  defp chip_classes(true, "cyber"),
    do: "border-mint-ink/30 bg-mint font-semibold text-mint-ink"

  defp chip_classes(true, _value),
    do: "border-ink bg-ink font-semibold text-paper"

  defp chip_classes(false, _value),
    do: "border-line bg-surface/65 text-ink-soft hover:border-ink/50 hover:text-ink"

  defp chip_dot_color(true, "cyber", _default), do: "#0C4F35"
  defp chip_dot_color(false, "cyber", default), do: default
  defp chip_dot_color(_active, _value, default), do: default

  defp card_surface_classes(0), do: "border-card-strong bg-surface shadow-print"
  defp card_surface_classes(1), do: "border-line bg-paper-deep"
  defp card_surface_classes(_), do: "border-line/70 bg-paper-deep"

  defp deck(articles, index) do
    count = length(articles)
    depth = min(3, count)

    for offset <- 0..(depth - 1) do
      {Enum.at(articles, rem(index + offset, count)), offset}
    end
  end

  defp stack_style(0),
    do: "--stack-y: 0px; --stack-rot: 0deg; --stack-scale: 1; --stack-opacity: 1;"

  defp stack_style(1),
    do: "--stack-y: 10px; --stack-rot: -1.4deg; --stack-scale: 0.97; --stack-opacity: 0.78;"

  defp stack_style(_),
    do: "--stack-y: 18px; --stack-rot: 1.4deg; --stack-scale: 0.94; --stack-opacity: 0.5;"

  defp format_counter(current, total) do
    wrapped = rem(current - 1, total) + 1
    "#{pad2(wrapped)} / #{pad2(total)}"
  end

  defp pad2(n), do: n |> to_string() |> String.pad_leading(2, "0")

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
