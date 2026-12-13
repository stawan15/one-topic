defmodule OneTopicWeb.AboutLive do
  use OneTopicWeb, :live_view

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "About")
     |> assign(
       :page_description,
       "What One Topic is, where the news comes from, and how the briefs are made."
     )
     |> assign(:active, :about)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} active={@active}>
      <div class="mx-auto max-w-3xl animate-rise">
        <p class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">About</p>
        <h1 class="mt-4 text-balance font-serif text-4xl font-semibold tracking-tight text-ink sm:text-5xl">
          The news, one topic at a time.
        </h1>

        <div class="mt-8 space-y-6 text-pretty text-lg leading-8 text-ink/85">
          <p>
            One Topic is a short daily news brief. It picks one important story and explains it
            in simple English. The goal is to help you understand one thing well in about 90
            seconds.
          </p>
          <p>
            There is no endless feed here. You read one topic, and you are done. If you want
            more, the sources are at the bottom of every brief.
          </p>
        </div>

        <div class="mt-10 grid gap-3 sm:grid-cols-3">
          <div class="rounded-2xl border border-line bg-white/55 p-5">
            <p class="font-serif text-2xl font-semibold text-ink">90 sec</p>
            <p class="mt-1 text-sm leading-6 text-muted">
              The full brief, including why it matters and the words to know.
            </p>
          </div>
          <div class="rounded-2xl border border-line bg-white/55 p-5">
            <p class="font-serif text-2xl font-semibold text-ink">One topic</p>
            <p class="mt-1 text-sm leading-6 text-muted">
              No feed. No infinite scroll. One important story, then back to your day.
            </p>
          </div>
          <div class="rounded-2xl border border-line bg-white/55 p-5">
            <p class="font-serif text-2xl font-semibold text-ink">Simple English</p>
            <p class="mt-1 text-sm leading-6 text-muted">
              Short sentences, common words, and a small glossary for the hard ones.
            </p>
          </div>
        </div>

        <section class="mt-10 rounded-3xl border border-line bg-white/60 p-6 sm:p-8">
          <h2 class="font-serif text-2xl font-semibold text-ink">Where the news comes from</h2>
          <p class="mt-3 text-base leading-7 text-muted">
            Headlines come from public RSS feeds from publishers such as BBC, The Guardian,
            NPR, Al Jazeera, Ars Technica, NASA, and ESPN. The editor picks one story, checks
            the facts, and writes the final brief. One Topic does not copy the full article.
            Every brief links to the original source so you can read more.
          </p>
        </section>

        <section class="mt-6 rounded-3xl border border-line bg-white/60 p-6 sm:p-8">
          <h2 class="font-serif text-2xl font-semibold text-ink">How the briefs are made</h2>
          <p class="mt-3 text-base leading-7 text-muted">
            A human chooses the story and publishes the brief. AI tools may help with a first
            draft, but they do not publish by themselves. Names, numbers, and claims are checked
            before a brief goes live.
          </p>
        </section>

        <section class="mt-6 rounded-3xl border border-line bg-white/60 p-6 sm:p-8">
          <h2 class="font-serif text-2xl font-semibold text-ink">A note on English</h2>
          <p class="mt-3 text-base leading-7 text-muted">
            The briefs use short sentences and common words. Difficult words are explained in
            "Words to know". You can also press Listen to hear the brief read aloud by your
            browser.
          </p>
        </section>

        <div class="mt-10 flex flex-wrap items-center gap-3 rounded-3xl border border-accent/20 bg-accent-soft/60 p-6 sm:p-8">
          <div class="flex-1">
            <p class="font-serif text-2xl font-semibold text-ink">One short email each morning.</p>
            <p class="mt-1 text-sm leading-6 text-muted">
              Get the day's brief in your inbox. Unsubscribe anytime.
            </p>
          </div>
          <.link
            navigate={~p"/subscribe"}
            class="inline-flex items-center gap-2 rounded-full bg-ink px-5 py-2.5 text-sm font-semibold text-paper transition hover:bg-accent"
          >
            Subscribe <.icon name="hero-arrow-right" class="size-4" />
          </.link>
        </div>
      </div>
    </Layouts.app>
    """
  end
end
