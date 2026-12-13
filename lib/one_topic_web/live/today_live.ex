defmodule OneTopicWeb.TodayLive do
  use OneTopicWeb, :live_view

  import OneTopicWeb.TopicComponents

  alias OneTopic.News

  @impl true
  def mount(_params, _session, socket) do
    topic = News.get_today_topic()
    previous_topic = topic && News.get_previous_topic(topic)

    {:ok,
     socket
     |> assign(:page_title, "Today's brief")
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
    <Layouts.app flash={@flash} active={@active}>
      <%= if @topic do %>
        <div class="grid gap-10 lg:grid-cols-[minmax(0,1fr)_15rem] lg:gap-14">
          <div class="min-w-0">
            <.brief topic={@topic} mode={@mode} previous_topic={@previous_topic} />
          </div>

          <aside class="hidden lg:block">
            <div class="sticky top-28 space-y-5 border-l border-line pl-5">
              <p class="text-[11px] font-semibold uppercase tracking-[0.22em] text-muted">
                Today's brief
              </p>
              <p class="text-sm leading-6 text-muted">
                One topic. About 90 seconds. Then back to your day.
              </p>

              <div class="rounded-2xl border border-line bg-white/55 p-4">
                <p class="text-sm font-semibold text-ink">Want it in your inbox?</p>
                <p class="mt-1 text-sm leading-6 text-muted">
                  A short email each morning. No feed, no noise.
                </p>
                <.link
                  navigate={~p"/subscribe"}
                  class="mt-3 inline-flex items-center gap-1 text-sm font-semibold text-accent transition hover:text-ink"
                >
                  Subscribe <.icon name="hero-arrow-right" class="size-3.5" />
                </.link>
              </div>

              <p class="text-xs leading-5 text-muted">
                Want the full story? The sources are at the bottom of every brief.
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
            No brief yet
          </h1>
          <p class="mt-4 text-lg leading-8 text-muted">
            The next topic is being prepared. Check back soon, or read a previous brief.
          </p>
          <.link
            navigate={~p"/archive"}
            class="mt-6 inline-flex items-center gap-2 rounded-full bg-ink px-5 py-2.5 text-sm font-semibold text-paper transition hover:bg-accent"
          >
            Browse the archive <.icon name="hero-arrow-right" class="size-4" />
          </.link>
        </div>
      <% end %>
    </Layouts.app>
    """
  end
end
