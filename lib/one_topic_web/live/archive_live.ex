defmodule OneTopicWeb.ArchiveLive do
  use OneTopicWeb, :live_view

  import OneTopicWeb.TopicComponents

  alias OneTopic.News
  alias OneTopicWeb.Locale

  @impl true
  def mount(_params, session, socket) do
    locale = Locale.from_session(session)
    topics = News.list_published_topics(locale)

    {:ok,
     socket
     |> assign(:locale, locale)
     |> assign(:page_title, t(locale, :archive_title))
     |> assign(:page_description, t(locale, :archive_text))
     |> assign(:active, :archive)
     |> stream(:topics, topics)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} active={@active} locale={@locale}>
      <div class="mx-auto max-w-3xl">
        <header class="max-w-2xl animate-rise">
          <p class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">
            {t(@locale, :archive_title)}
          </p>
          <h1 class="mt-4 text-balance font-serif text-4xl font-semibold tracking-tight text-ink sm:text-5xl">
            {t(@locale, :archive_heading)}
          </h1>
          <p class="mt-4 text-lg leading-8 text-muted">
            {t(@locale, :archive_text)}
          </p>
        </header>

        <div id="archive" phx-update="stream" class="mt-10 grid gap-3">
          <div :for={{id, topic} <- @streams.topics} id={id}>
            <.archive_card topic={topic} locale={@locale} />
          </div>
          <div
            id="archive-empty"
            class="hidden rounded-3xl border border-dashed border-line p-8 text-center text-muted only:block"
          >
            {t(@locale, :archive_empty)}
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end
end
