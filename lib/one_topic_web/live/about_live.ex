defmodule OneTopicWeb.AboutLive do
  use OneTopicWeb, :live_view

  alias OneTopicWeb.Locale

  @impl true
  def mount(_params, session, socket) do
    locale = Locale.from_session(session)

    {:ok,
     socket
     |> assign(:locale, locale)
     |> assign(:page_title, t(locale, :about_title))
     |> assign(:page_description, t(locale, :about_p1))
     |> assign(:active, :about)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} active={@active} locale={@locale}>
      <div class="mx-auto max-w-3xl animate-rise">
        <p class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">
          {t(@locale, :about_title)}
        </p>
        <h1 class="mt-4 text-balance font-serif text-4xl font-semibold tracking-tight text-ink sm:text-5xl">
          {t(@locale, :about_heading)}
        </h1>

        <div class="mt-8 space-y-6 text-pretty text-lg leading-8 text-ink/85">
          <p>{t(@locale, :about_p1)}</p>
          <p>{t(@locale, :about_p2)}</p>
        </div>

        <div class="mt-10 grid gap-3 sm:grid-cols-3">
          <div class="rounded-2xl border border-line bg-white/55 p-5">
            <p class="font-serif text-2xl font-semibold text-ink">{t(@locale, :about_stat1)}</p>
            <p class="mt-1 text-sm leading-6 text-muted">{t(@locale, :about_stat1_text)}</p>
          </div>
          <div class="rounded-2xl border border-line bg-white/55 p-5">
            <p class="font-serif text-2xl font-semibold text-ink">{t(@locale, :about_stat2)}</p>
            <p class="mt-1 text-sm leading-6 text-muted">{t(@locale, :about_stat2_text)}</p>
          </div>
          <div class="rounded-2xl border border-line bg-white/55 p-5">
            <p class="font-serif text-2xl font-semibold text-ink">{t(@locale, :about_stat3)}</p>
            <p class="mt-1 text-sm leading-6 text-muted">{t(@locale, :about_stat3_text)}</p>
          </div>
        </div>

        <section class="mt-10 rounded-3xl border border-line bg-white/60 p-6 sm:p-8">
          <h2 class="font-serif text-2xl font-semibold text-ink">
            {t(@locale, :about_sources_title)}
          </h2>
          <p class="mt-3 text-base leading-7 text-muted">
            {t(@locale, :about_sources_text)}
          </p>
        </section>

        <section class="mt-6 rounded-3xl border border-line bg-white/60 p-6 sm:p-8">
          <h2 class="font-serif text-2xl font-semibold text-ink">
            {t(@locale, :about_made_title)}
          </h2>
          <p class="mt-3 text-base leading-7 text-muted">
            {t(@locale, :about_made_text)}
          </p>
        </section>

        <section class="mt-6 rounded-3xl border border-line bg-white/60 p-6 sm:p-8">
          <h2 class="font-serif text-2xl font-semibold text-ink">
            {t(@locale, :about_english_title)}
          </h2>
          <p class="mt-3 text-base leading-7 text-muted">
            {t(@locale, :about_english_text)}
          </p>
        </section>

        <div class="mt-10 flex flex-wrap items-center gap-3 rounded-3xl border border-accent/20 bg-accent-soft/60 p-6 sm:p-8">
          <div class="flex-1">
            <p class="font-serif text-2xl font-semibold text-ink">
              {t(@locale, :about_cta_title)}
            </p>
            <p class="mt-1 text-sm leading-6 text-muted">
              {t(@locale, :about_cta_text)}
            </p>
          </div>
          <.link
            navigate={~p"/subscribe"}
            class="inline-flex items-center gap-2 rounded-full bg-ink px-5 py-2.5 text-sm font-semibold text-paper transition hover:bg-accent"
          >
            {t(@locale, :nav_subscribe)} <.icon name="hero-arrow-right" class="size-4" />
          </.link>
        </div>
      </div>
    </Layouts.app>
    """
  end
end
