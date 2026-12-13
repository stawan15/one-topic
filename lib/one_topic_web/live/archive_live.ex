defmodule OneTopicWeb.ArchiveLive do
  use OneTopicWeb, :live_view

  import OneTopicWeb.TopicComponents

  alias OneTopic.News

  @impl true
  def mount(_params, _session, socket) do
    topics = News.list_published_topics()

    {:ok,
     socket
     |> assign(:page_title, "Archive")
     |> assign(:page_description, "Every One Topic brief, newest first.")
     |> assign(:active, :archive)
     |> stream(:topics, topics)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} active={@active}>
      <div class="mx-auto max-w-3xl">
        <header class="max-w-2xl animate-rise">
          <p class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">Archive</p>
          <h1 class="mt-4 text-balance font-serif text-4xl font-semibold tracking-tight text-ink sm:text-5xl">
            Every brief, newest first.
          </h1>
          <p class="mt-4 text-lg leading-8 text-muted">
            One important topic from each day. Read in 90 seconds. No feed, no endless scroll.
          </p>
        </header>

        <div id="archive" phx-update="stream" class="mt-10 grid gap-3">
          <div :for={{id, topic} <- @streams.topics} id={id}>
            <.archive_card topic={topic} />
          </div>
          <div
            id="archive-empty"
            class="hidden rounded-3xl border border-dashed border-line p-8 text-center text-muted only:block"
          >
            No briefs yet. The first one is on its way.
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end
end
