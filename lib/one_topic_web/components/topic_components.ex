defmodule OneTopicWeb.TopicComponents do
  @moduledoc """
  The reading experience: one topic, three sections, no distractions.
  """

  use OneTopicWeb, :html

  alias OneTopicWeb.Locale

  attr :topic, :map, required: true
  attr :mode, :atom, default: :full
  attr :previous_topic, :map, default: nil
  attr :locale, :string, default: "en"

  def brief(assigns) do
    ~H"""
    <article id="brief" class="animate-rise">
      <.topic_header topic={@topic} locale={@locale} />
      <.summary topic={@topic} />
      <.brief_controls topic={@topic} mode={@mode} locale={@locale} />
      <.what_happened topic={@topic} locale={@locale} />
      <.why_it_matters :if={@mode == :full} topic={@topic} locale={@locale} />
      <.glossary :if={@mode == :full} topic={@topic} locale={@locale} />
      <.sources topic={@topic} locale={@locale} />
      <.end_card topic={@topic} previous_topic={@previous_topic} locale={@locale} />

      <div id="brief-listen-text" class="sr-only" aria-hidden="true">
        <p>{@topic.title}</p>
        <p>{@topic.summary}</p>
        <p>{t(@locale, :what_happened)}.</p>
        <p :for={bullet <- @topic.bullets}>{bullet}</p>
        <%= if @mode == :full do %>
          <p>{t(@locale, :why_it_matters)}.</p>
          <p>{@topic.why_matters}</p>
          <p :if={@topic.glossary_terms != []}>{t(@locale, :words_to_know)}.</p>
          <p :for={term <- @topic.glossary_terms}>{term.term}: {term.definition}</p>
        <% end %>
      </div>
    </article>
    """
  end

  attr :topic, :map, required: true
  attr :locale, :string, default: "en"

  def topic_header(assigns) do
    ~H"""
    <header class="animate-rise">
      <div class="flex flex-wrap items-center gap-x-3 gap-y-1.5 text-[11px] font-semibold uppercase tracking-[0.18em] text-muted">
        <span class="text-accent">{Locale.category(@locale, @topic.category)}</span>
        <span class="size-1 rounded-full bg-line"></span>
        <time datetime={Date.to_iso8601(@topic.published_on)}>
          {Locale.format_date(@locale, @topic.published_on)}
        </time>
        <span class="size-1 rounded-full bg-line"></span>
        <span>{Locale.reading_time(@locale, @topic.read_seconds)}</span>
        <span class="size-1 rounded-full bg-line"></span>
        <span>{Locale.level(@locale, @topic.level)}</span>
      </div>

      <h1 class="mt-5 max-w-4xl text-balance font-serif text-4xl font-semibold leading-[1.08] tracking-tight text-ink sm:text-5xl md:text-[3.5rem]">
        {@topic.title}
      </h1>
    </header>
    """
  end

  attr :topic, :map, required: true

  def summary(assigns) do
    ~H"""
    <p class="mt-6 max-w-3xl text-pretty text-xl leading-8 text-muted sm:text-2xl sm:leading-9">
      {@topic.summary}
    </p>
    """
  end

  attr :topic, :map, required: true
  attr :mode, :atom, required: true
  attr :locale, :string, default: "en"

  def brief_controls(assigns) do
    ~H"""
    <div class="mt-7 flex flex-wrap items-center gap-2">
      <div
        class="flex items-center rounded-full border border-line bg-white/60 p-1"
        role="group"
        aria-label="Reading mode"
      >
        <button
          type="button"
          phx-click="set_mode"
          phx-value-mode="quick"
          aria-pressed={to_string(@mode == :quick)}
          class={[
            "rounded-full px-3.5 py-1.5 text-xs font-semibold transition",
            if(@mode == :quick,
              do: "bg-ink text-paper",
              else: "text-muted hover:text-ink"
            )
          ]}
        >
          {t(@locale, :mode_quick)}
        </button>
        <button
          type="button"
          phx-click="set_mode"
          phx-value-mode="full"
          aria-pressed={to_string(@mode == :full)}
          class={[
            "rounded-full px-3.5 py-1.5 text-xs font-semibold transition",
            if(@mode == :full,
              do: "bg-ink text-paper",
              else: "text-muted hover:text-ink"
            )
          ]}
        >
          {t(@locale, :mode_full)}
        </button>
      </div>

      <button
        id="listen-button"
        type="button"
        phx-hook=".Listen"
        data-listen-text="brief-listen-text"
        data-listen-label={t(@locale, :listen)}
        data-stop-label={t(@locale, :stop)}
        data-speech-lang={if @topic.locale == "th", do: "th-TH", else: "en-US"}
        aria-pressed="false"
        class="inline-flex items-center gap-2 rounded-full border border-line bg-white/60 px-4 py-2 text-xs font-semibold text-ink transition hover:border-accent/40 hover:bg-white"
      >
        <span data-listen-icon class="contents">
          <.icon name="hero-speaker-wave" class="size-4" />
        </span>
        <span data-listen-label>{t(@locale, :listen)}</span>
      </button>

      <span class="ml-auto hidden text-xs text-muted sm:inline">
        <%= if @mode == :quick do %>
          {t(@locale, :mode_quick_hint)}
        <% else %>
          {t(@locale, :mode_full_hint)}
        <% end %>
      </span>
    </div>

    <script :type={Phoenix.LiveView.ColocatedHook} name=".Listen">
      export default {
        mounted() {
          if (!("speechSynthesis" in window)) {
            this.el.hidden = true
            return
          }

          this.label = this.el.querySelector("[data-listen-label]")
          this.icon = this.el.querySelector("[data-listen-icon] > span")
          this.listenLabel = this.el.dataset.listenLabel || "Listen"
          this.stopLabel = this.el.dataset.stopLabel || "Stop"

          this.setSpeaking = (value) => {
            this.el.setAttribute("aria-pressed", String(value))
            if (this.label) this.label.textContent = value ? this.stopLabel : this.listenLabel
            if (this.icon) {
              this.icon.className = value
                ? "hero-stop size-4"
                : "hero-speaker-wave size-4"
            }
          }

          this.el.addEventListener("click", () => {
            if (window.speechSynthesis.speaking || window.speechSynthesis.pending) {
              window.speechSynthesis.cancel()
              this.setSpeaking(false)
              return
            }

            const target = document.getElementById(this.el.dataset.listenText)
            const text = target?.innerText?.trim()
            if (!text) return

            const utterance = new SpeechSynthesisUtterance(text)
            utterance.lang = this.el.dataset.speechLang || "en-US"
            utterance.rate = 0.92
            utterance.onend = () => this.setSpeaking(false)
            utterance.onerror = () => this.setSpeaking(false)

            this.setSpeaking(true)
            window.speechSynthesis.speak(utterance)
          })
        },
        destroyed() {
          window.speechSynthesis?.cancel()
        }
      }
    </script>
    """
  end

  attr :topic, :map, required: true
  attr :locale, :string, default: "en"

  def what_happened(assigns) do
    ~H"""
    <section id="what-happened" class="mt-10 border-t border-line pt-7">
      <h2 class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">
        {t(@locale, :what_happened)}
      </h2>
      <ol class="mt-5 space-y-4">
        <li :for={{bullet, index} <- Enum.with_index(@topic.bullets, 1)} class="flex gap-4">
          <span class="mt-0.5 font-serif text-lg font-semibold text-accent/70">
            {String.pad_leading(to_string(index), 2, "0")}
          </span>
          <p class="text-pretty text-lg leading-8 text-ink">{bullet}</p>
        </li>
      </ol>
    </section>
    """
  end

  attr :topic, :map, required: true
  attr :locale, :string, default: "en"

  def why_it_matters(assigns) do
    ~H"""
    <section id="why-it-matters" class="mt-10 border-t border-line pt-7">
      <h2 class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">
        {t(@locale, :why_it_matters)}
      </h2>
      <p class="mt-4 max-w-3xl text-pretty text-lg leading-8 text-ink/85">
        {@topic.why_matters}
      </p>
    </section>
    """
  end

  attr :topic, :map, required: true
  attr :locale, :string, default: "en"

  def glossary(assigns) do
    ~H"""
    <section
      :if={@topic.glossary_terms != []}
      id="words-to-know"
      class="mt-10 border-t border-line pt-7"
    >
      <h2 class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">
        {t(@locale, :words_to_know)}
      </h2>
      <dl class="mt-5 grid gap-3 sm:grid-cols-2">
        <div
          :for={term <- @topic.glossary_terms}
          class="rounded-2xl border border-line bg-white/55 px-4 py-3.5"
        >
          <dt class="font-semibold text-ink">{term.term}</dt>
          <dd class="mt-1 text-sm leading-6 text-muted">{term.definition}</dd>
        </div>
      </dl>
    </section>
    """
  end

  attr :topic, :map, required: true
  attr :locale, :string, default: "en"

  def sources(assigns) do
    ~H"""
    <section
      :if={@topic.source_url}
      class="mt-10 border-t border-line pt-7"
    >
      <h2 class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">
        {t(@locale, :sources)}
      </h2>
      <p class="mt-3 max-w-2xl text-sm leading-6 text-muted">
        {t(@locale, :summary_note)}
        <a
          href={@topic.source_url}
          target="_blank"
          rel="noopener noreferrer"
          class="inline-flex items-center gap-1 font-medium text-ink underline decoration-accent/40 underline-offset-4 transition hover:decoration-accent"
        >
          {t(@locale, :read_original, %{source: @topic.source_name || t(@locale, :source_fallback)})}
          <.icon name="hero-arrow-up-right" class="size-3.5" />
        </a>
      </p>
    </section>
    """
  end

  attr :topic, :map, required: true
  attr :previous_topic, :map, default: nil
  attr :locale, :string, default: "en"

  def end_card(assigns) do
    ~H"""
    <section class="mt-12 rounded-3xl border border-line bg-white/65 p-6 sm:p-8">
      <div class="flex flex-col gap-5 sm:flex-row sm:items-center sm:justify-between">
        <div>
          <p class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">
            {t(@locale, :end_title)}
          </p>
          <p class="mt-2 max-w-md text-lg leading-7 text-ink">
            {t(@locale, :end_text)}
          </p>
        </div>
        <div class="flex flex-wrap gap-2">
          <.link
            :if={@previous_topic}
            navigate={~p"/topics/#{@previous_topic.slug}"}
            class="inline-flex items-center gap-2 rounded-full border border-line bg-white/70 px-4 py-2.5 text-sm font-semibold text-ink transition hover:border-accent/40 hover:bg-white"
          >
            {t(@locale, :previous_brief)} <.icon name="hero-arrow-left" class="size-3.5" />
          </.link>
          <.link
            navigate={~p"/subscribe"}
            class="inline-flex items-center gap-2 rounded-full bg-ink px-4 py-2.5 text-sm font-semibold text-paper transition hover:bg-accent"
          >
            {t(@locale, :get_by_email)} <.icon name="hero-envelope" class="size-3.5" />
          </.link>
        </div>
      </div>
    </section>
    """
  end

  attr :topic, :map, required: true
  attr :locale, :string, default: "en"

  def archive_card(assigns) do
    ~H"""
    <.link
      navigate={~p"/topics/#{@topic.slug}"}
      class="group block rounded-3xl border border-line bg-white/55 p-5 transition hover:border-accent/30 hover:bg-white sm:p-6"
    >
      <div class="flex flex-wrap items-center gap-x-3 gap-y-1 text-[11px] font-semibold uppercase tracking-[0.16em] text-muted">
        <span class="text-accent">{Locale.category(@locale, @topic.category)}</span>
        <span class="size-1 rounded-full bg-line"></span>
        <time datetime={Date.to_iso8601(@topic.published_on)}>
          {Locale.format_date(@locale, @topic.published_on)}
        </time>
        <span class="size-1 rounded-full bg-line"></span>
        <span>{Locale.reading_time(@locale, @topic.read_seconds)}</span>
      </div>
      <h2 class="mt-3 font-serif text-2xl font-semibold leading-snug tracking-tight text-ink transition group-hover:text-accent sm:text-3xl">
        {@topic.title}
      </h2>
      <p class="mt-2 text-base leading-7 text-muted">{@topic.summary}</p>
      <span class="mt-4 inline-flex items-center gap-1 text-sm font-semibold text-ink">
        {t(@locale, :read_brief)}
        <.icon
          name="hero-arrow-right"
          class="size-3.5 transition-transform group-hover:translate-x-0.5"
        />
      </span>
    </.link>
    """
  end
end
