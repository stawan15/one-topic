defmodule OneTopicWeb.SwipeLive do
  use OneTopicWeb, :live_view

  alias OneTopic.News
  alias OneTopicWeb.Locale

  @impl true
  def mount(_params, session, socket) do
    locale = Locale.from_session(session)
    topics = News.list_published_topics(locale)

    {:ok,
     socket
     |> assign(:locale, locale)
     |> assign(:page_title, t(locale, :swipe_title))
     |> assign(:page_description, t(locale, :swipe_intro))
     |> assign(:active, :swipe)
     |> assign(:topics, topics)
     |> assign(:topics_count, length(topics))
     |> assign(:index, 0)}
  end

  @impl true
  def handle_event("next", _params, socket) do
    count = socket.assigns.topics_count

    if count == 0 do
      {:noreply, socket}
    else
      {:noreply, assign(socket, :index, rem(socket.assigns.index + 1, count))}
    end
  end

  def handle_event("prev", _params, socket) do
    count = socket.assigns.topics_count

    if count == 0 do
      {:noreply, socket}
    else
      {:noreply, assign(socket, :index, rem(socket.assigns.index - 1 + count, count))}
    end
  end

  def handle_event("open", %{"key" => slug}, socket) do
    case Enum.find(socket.assigns.topics, &(&1.slug == slug)) do
      nil -> {:noreply, socket}
      topic -> {:noreply, push_navigate(socket, to: ~p"/topics/#{topic.slug}")}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} active={@active} locale={@locale}>
      <div class="mx-auto max-w-lg">
        <header class="text-center animate-rise">
          <p class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">
            {t(@locale, :swipe_title)}
          </p>
          <h1 class="mt-3 text-balance font-serif text-3xl font-semibold tracking-tight text-ink sm:text-4xl">
            {t(@locale, :swipe_heading)}
          </h1>
          <p class="mx-auto mt-3 hidden max-w-md text-sm leading-6 text-muted sm:block sm:text-base">
            {t(@locale, :swipe_intro)}
          </p>
        </header>

        <%= if @topics_count == 0 do %>
          <div class="mt-10 rounded-3xl border border-dashed border-line bg-white/45 p-10 text-center">
            <p class="text-lg font-semibold text-ink">{t(@locale, :swipe_empty)}</p>
            <.link
              navigate={~p"/archive"}
              class="mt-5 inline-flex items-center gap-2 rounded-full bg-ink px-5 py-2.5 text-sm font-semibold text-paper transition hover:bg-accent"
            >
              {t(@locale, :browse_archive)} <.icon name="hero-arrow-right" class="size-4" />
            </.link>
          </div>
        <% else %>
          <div class="mt-6 flex items-center justify-between gap-3 text-xs font-semibold text-muted">
            <span>
              {t(@locale, :swipe_progress, %{current: @index + 1, total: @topics_count})}
            </span>
            <span class="hidden sm:inline">{t(@locale, :swipe_tap_hint)}</span>
          </div>

          <div class="mt-2 flex gap-1" aria-hidden="true">
            <span
              :for={i <- 0..(@topics_count - 1)}
              class={[
                "h-1 flex-1 rounded-full transition-colors",
                if(i == @index, do: "bg-accent", else: "bg-line")
              ]}
            >
            </span>
          </div>

          <div
            id="swipe-deck"
            phx-hook="SwipeDeck"
            class="relative mx-auto mt-5 h-[clamp(260px,calc(100dvh-24rem),560px)] w-full select-none"
          >
            <%= if @topics_count > 0 do %>
              <div
                :for={{topic, offset} <- deck(@topics, @index)}
                id={"swipe-card-#{offset}"}
                data-card
                data-offset={offset}
                data-top={to_string(offset == 0)}
                data-open-key={topic.slug}
                aria-hidden={to_string(offset != 0)}
                style={
                  "--stack-y: #{offset * 14}px; --stack-scale: #{1 - offset * 0.035}; --stack-opacity: #{1 - offset * 0.18};"
                }
                class="swipe-card flex flex-col overflow-hidden rounded-[2rem] border border-line bg-white/90 p-5 shadow-[0_24px_60px_-38px_rgba(30,27,22,0.45)] backdrop-blur sm:p-8"
              >
                <div class="flex flex-wrap items-center gap-x-3 gap-y-1 text-[11px] font-semibold uppercase tracking-[0.16em] text-muted">
                  <span class="text-accent">{Locale.category(@locale, topic.category)}</span>
                  <span class="size-1 rounded-full bg-line"></span>
                  <time datetime={Date.to_iso8601(topic.published_on)}>
                    {Locale.format_date(@locale, topic.published_on)}
                  </time>
                  <span class="size-1 rounded-full bg-line"></span>
                  <span>{Locale.reading_time(@locale, topic.read_seconds)}</span>
                </div>

                <h2 class="mt-4 line-clamp-3 font-serif text-2xl font-semibold leading-tight tracking-tight text-ink sm:mt-5 sm:line-clamp-4 sm:text-4xl">
                  {topic.title}
                </h2>

                <p class="mt-3 line-clamp-3 text-sm leading-6 text-muted sm:mt-4 sm:line-clamp-5 sm:text-lg sm:leading-8">
                  {topic.summary}
                </p>

                <div class="mt-auto flex items-center justify-between gap-3 border-t border-line/80 pt-4 text-sm font-semibold text-ink sm:pt-5">
                  <span class="inline-flex items-center gap-2 text-muted">
                    <span class="grid size-7 place-items-center rounded-full bg-accent-soft text-accent">
                      <.icon name="hero-hand-raised" class="size-4" />
                    </span>
                    {t(@locale, :swipe_tap_hint)}
                  </span>
                  <.icon name="hero-arrow-right" class="size-5 text-accent" />
                </div>
              </div>
            <% end %>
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

            <.link
              navigate={~p"/topics/#{Enum.at(@topics, @index).slug}"}
              class="inline-flex items-center justify-center gap-2 rounded-full bg-ink px-3 py-3 text-sm font-semibold text-paper transition hover:bg-accent"
            >
              {t(@locale, :swipe_read)} <.icon name="hero-arrow-up-right" class="size-4" />
            </.link>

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
        <% end %>
      </div>
    </Layouts.app>
    """
  end

  defp deck(topics, index) do
    count = length(topics)
    depth = min(3, count)

    for offset <- 0..(depth - 1) do
      {Enum.at(topics, rem(index + offset, count)), offset}
    end
  end
end
