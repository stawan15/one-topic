defmodule OneTopicWeb.TodayLive do
  use OneTopicWeb, :live_view

  import OneTopicWeb.TopicComponents

  alias OneTopic.News
  alias OneTopicWeb.Locale

  @impl true
  def mount(_params, session, socket) do
    locale = Locale.from_session(session)
    topic = News.get_today_topic(locale)
    previous_topic = topic && News.get_previous_topic(topic)

    {:ok,
     socket
     |> assign(:locale, locale)
     |> assign(:page_title, t(locale, :today_title))
     |> assign(:page_description, topic && topic.summary)
     |> assign(:active, :today)
     |> assign(:topic, topic)
     |> assign(:previous_topic, previous_topic)
     |> assign(:mode, :full)}
  end

  @impl true
  def handle_event("set_mode", %{"mode" => mode}, socket) when mode in ["quick", "full"] do
    {:noreply, assign(socket, :mode, if(mode == "quick", do: :quick, else: :full))}
  end

  def handle_event("set_mode", _params, socket), do: {:noreply, socket}

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} active={@active} locale={@locale}>
      <%= if @topic do %>
        <div class="grid gap-10 lg:grid-cols-[minmax(0,1fr)_15rem] lg:gap-14">
          <div class="min-w-0">
            <.link
              navigate={~p"/news"}
              class="mb-6 flex items-center justify-between gap-3 rounded-2xl border border-line bg-white/70 px-4 py-3 transition hover:border-accent/40 hover:bg-white lg:hidden"
            >
              <span>
                <span class="block text-sm font-semibold text-ink">
                  {t(@locale, :news_cta_title)}
                </span>
                <span class="mt-0.5 block text-xs leading-5 text-muted">
                  {t(@locale, :news_cta_text)}
                </span>
              </span>
              <.icon name="hero-newspaper" class="size-5 shrink-0 text-accent" />
            </.link>

            <.brief topic={@topic} mode={@mode} previous_topic={@previous_topic} />
          </div>

          <aside class="hidden lg:block">
            <div class="sticky top-28 space-y-5 border-l border-line pl-5">
              <p class="text-[11px] font-semibold uppercase tracking-[0.22em] text-muted">
                {t(@locale, :today_sidebar_label)}
              </p>
              <p class="text-sm leading-6 text-muted">
                {t(@locale, :today_sidebar_text)}
              </p>

              <.link
                navigate={~p"/news"}
                class="block rounded-2xl border border-accent/20 bg-accent-soft/60 p-4 transition hover:border-accent/50"
              >
                <p class="text-sm font-semibold text-ink">{t(@locale, :news_cta_title)}</p>
                <p class="mt-1 text-sm leading-6 text-muted">{t(@locale, :news_cta_text)}</p>
                <span class="mt-3 inline-flex items-center gap-1 text-sm font-semibold text-accent">
                  {t(@locale, :nav_news)} <.icon name="hero-arrow-right" class="size-3.5" />
                </span>
              </.link>

              <div class="rounded-2xl border border-line bg-white/55 p-4">
                <p class="text-sm font-semibold text-ink">{t(@locale, :inbox_title)}</p>
                <p class="mt-1 text-sm leading-6 text-muted">
                  {t(@locale, :inbox_text)}
                </p>
                <.link
                  navigate={~p"/subscribe"}
                  class="mt-3 inline-flex items-center gap-1 text-sm font-semibold text-accent transition hover:text-ink"
                >
                  {t(@locale, :nav_subscribe)} <.icon name="hero-arrow-right" class="size-3.5" />
                </.link>
              </div>

              <p class="text-xs leading-5 text-muted">
                {t(@locale, :inbox_footnote)}
              </p>
            </div>
          </aside>
        </div>
      <% else %>
        <div class="mx-auto max-w-2xl py-16 text-center">
          <p class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">
            One Topic
          </p>
          <h1 class="mt-4 font-serif text-4xl font-semibold tracking-tight text-ink">
            {t(@locale, :no_brief_title)}
          </h1>
          <p class="mt-4 text-lg leading-8 text-muted">
            {t(@locale, :no_brief_text)}
          </p>
          <.link
            navigate={~p"/archive"}
            class="mt-6 inline-flex items-center gap-2 rounded-full bg-ink px-5 py-2.5 text-sm font-semibold text-paper transition hover:bg-accent"
          >
            {t(@locale, :browse_archive)} <.icon name="hero-arrow-right" class="size-4" />
          </.link>
        </div>
      <% end %>
    </Layouts.app>
    """
  end
end
