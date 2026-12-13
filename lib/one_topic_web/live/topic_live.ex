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
         |> assign(:active, :archive)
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
         |> assign(:active, :archive)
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
        <div class="mx-auto max-w-2xl py-16 text-center">
          <p class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">
            {t(@locale, :not_found)}
          </p>
          <h1 class="mt-4 font-serif text-4xl font-semibold tracking-tight text-ink">
            {t(@locale, :brief_not_here)}
          </h1>
          <p class="mt-4 text-lg leading-8 text-muted">
            {t(@locale, :brief_not_here_text)}
          </p>
          <.link
            navigate={~p"/archive"}
            class="mt-6 inline-flex items-center gap-2 rounded-full bg-ink px-5 py-2.5 text-sm font-semibold text-paper transition hover:bg-accent"
          >
            {t(@locale, :browse_archive)} <.icon name="hero-arrow-right" class="size-4" />
          </.link>
        </div>
      <% else %>
        <div class="mx-auto max-w-3xl">
          <.brief
            topic={@topic}
            mode={@mode}
            previous_topic={@previous_topic}
            locale={@locale}
          />

          <.link
            navigate={~p"/archive"}
            class="mt-8 inline-flex items-center gap-2 text-sm font-semibold text-muted transition hover:text-ink"
          >
            <.icon name="hero-arrow-left" class="size-4" /> {t(@locale, :all_briefs)}
          </.link>
        </div>
      <% end %>
    </Layouts.app>
    """
  end
end
