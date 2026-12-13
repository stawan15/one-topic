defmodule OneTopicWeb.TopicLive do
  use OneTopicWeb, :live_view

  import OneTopicWeb.TopicComponents

  alias OneTopic.News
  alias OneTopicWeb.Locale

  @impl true
  def mount(%{"slug" => slug}, session, socket) do
    locale = Locale.from_session(session)

    case News.get_published_topic_by_slug(slug) do
      nil ->
        {:ok,
         socket
         |> assign(:locale, locale)
         |> assign(:page_title, t(locale, :not_found))
         |> assign(:page_description, nil)
         |> assign(:active, :brief)
         |> assign(:not_found, true)
         |> assign(:topic, nil)
         |> assign(:previous_topic, nil)
         |> assign(:mode, :full)}

      topic ->
        previous_topic = News.get_previous_topic(topic)

        {:ok,
         socket
         |> assign(:locale, locale)
         |> assign(:page_title, topic.title)
         |> assign(:page_description, topic.summary)
         |> assign(:active, :brief)
         |> assign(:not_found, false)
         |> assign(:topic, topic)
         |> assign(:previous_topic, previous_topic)
         |> assign(:mode, :full)}
    end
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
      <%= if @not_found do %>
        <div class="mx-auto max-w-lg py-12 text-center">
          <img
            src={~p"/images/art/empty-404.svg"}
            alt=""
            class="mx-auto h-40 w-auto object-contain"
            width="240"
            height="160"
          />
          <p class="mt-5 meta-mono text-signal-deep">
            {t(@locale, :not_found)}
          </p>
          <h1 class="mt-2 font-display text-3xl font-semibold text-ink sm:text-4xl">
            {t(@locale, :brief_not_here)}
          </h1>
          <p class="mt-3 text-base leading-7 text-ink-soft">
            {t(@locale, :brief_not_here_text)}
          </p>
          <.link
            navigate={~p"/brief"}
            class="mt-6 inline-flex min-h-12 items-center gap-2 rounded-full border border-card-strong bg-ink px-6 text-sm font-semibold text-paper btn-press hover:bg-signal hover:text-on-signal hover:border-signal"
          >
            {t(@locale, :browse_archive)} <.icon name="hero-arrow-right" class="size-4" />
          </.link>
        </div>
      <% else %>
        <div class="mx-auto max-w-[740px]">
          <.brief
            topic={@topic}
            mode={@mode}
            previous_topic={@previous_topic}
            locale={@locale}
          />

          <.link
            navigate={~p"/brief#brief-archive"}
            class="mt-8 inline-flex min-h-[44px] items-center gap-2 text-sm font-medium text-muted transition hover:text-ink"
          >
            <.icon name="hero-arrow-left" class="size-4" /> {t(@locale, :all_briefs)}
          </.link>
        </div>
      <% end %>
    </Layouts.app>
    """
  end
end
