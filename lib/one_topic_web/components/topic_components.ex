defmodule OneTopicWeb.TopicComponents do
  @moduledoc """
  Newspaper-inspired reading components with effortless Thai & English typography
  and editorial ink character illustrations.
  """

  use OneTopicWeb, :html

  alias OneTopicWeb.Locale

  attr :category, :string, required: true
  attr :class, :string, default: ""

  def category_dot(assigns) do
    ~H"""
    <span
      class={["inline-block size-1.5 shrink-0 rounded-full", @class]}
      style={"background-color: #{Locale.category_dot_color(@category)}"}
      aria-hidden="true"
    >
    </span>
    """
  end

  attr :topic, :map, required: true
  attr :mode, :atom, default: :full
  attr :previous_topic, :map, default: nil
  attr :locale, :string, default: "en"
  attr :show_vignette, :boolean, default: true

  def brief(assigns) do
    ~H"""
    <article id="brief" class="animate-rise">
      <.topic_header topic={@topic} locale={@locale} show_vignette={@show_vignette} />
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
  attr :show_vignette, :boolean, default: true

  def topic_header(assigns) do
    ~H"""
    <header>
      <div class="flex flex-wrap items-center gap-x-2.5 gap-y-1 text-muted">
        <span class="inline-flex items-center gap-1.5 text-ink">
          <.category_dot category={@topic.category} />
          <span class="meta-mono text-ink">{Locale.category(@locale, @topic.category)}</span>
        </span>
        <span class="text-line" aria-hidden="true">/</span>
        <time datetime={Date.to_iso8601(@topic.published_on)} class="meta-mono text-muted">
          {Locale.format_date(@locale, @topic.published_on)}
        </time>
        <span class="text-line" aria-hidden="true">/</span>
        <span class="meta-mono text-muted">
          {Locale.reading_time(@locale, @topic.read_seconds)}
        </span>
        <span class="text-line" aria-hidden="true">/</span>
        <span class="meta-mono text-muted">{Locale.level(@locale, @topic.level)}</span>
      </div>

      <div class={[
        "mt-4",
        @show_vignette && "grid items-center gap-6 sm:grid-cols-[minmax(0,1fr)_14.5rem] sm:gap-8"
      ]}>
        <div>
          <h1 class="text-balance font-display text-[34px] font-semibold leading-[1.15] text-ink sm:text-[46px]">
            {@topic.title}
          </h1>
          <p class="mt-4 text-pretty text-[18px] leading-[1.7] text-ink-soft thai-body sm:text-[20px]">
            {@topic.summary}
          </p>
        </div>

        <figure :if={@show_vignette} class="mx-auto w-full max-w-[260px] sm:max-w-none">
          <img
            src={Locale.category_art(@topic.category)}
            alt=""
            class="news-vignette w-full"
            width="460"
            height="259"
          />
        </figure>
      </div>
    </header>
    """
  end

  attr :topic, :map, required: true
  attr :mode, :atom, required: true
  attr :locale, :string, default: "en"

  def brief_controls(assigns) do
    ~H"""
    <div class="mt-6 flex flex-wrap items-center gap-2.5 border-y border-line py-3">
      <div
        class="inline-flex items-center rounded-full border border-line bg-surface/85 p-0.5"
        role="group"
        aria-label="Reading mode"
      >
        <button
          type="button"
          phx-click="set_mode"
          phx-value-mode="quick"
          aria-pressed={to_string(@mode == :quick)}
          class={[
            "min-h-[38px] rounded-full px-3.5 text-[13px] font-medium transition",
            if(@mode == :quick,
              do: "bg-ink font-semibold text-paper",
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
            "min-h-[38px] rounded-full px-3.5 text-[13px] font-medium transition",
            if(@mode == :full,
              do: "bg-ink font-semibold text-paper",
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
        class="inline-flex min-h-[42px] items-center gap-2 rounded-full border border-line bg-surface/85 px-4 text-[13px] font-medium text-ink transition hover:border-ink"
      >
        <span data-listen-waveform class="inline-flex h-3.5 items-center gap-[2px]" aria-hidden="true">
          <span class="wave-bar h-1.5 w-[2px] rounded-full bg-signal"></span>
          <span class="wave-bar h-3.5 w-[2px] rounded-full bg-ink"></span>
          <span class="wave-bar h-2.5 w-[2px] rounded-full bg-signal"></span>
          <span class="wave-bar h-2 w-[2px] rounded-full bg-ink"></span>
        </span>
        <span data-listen-label>{t(@locale, :listen)}</span>
      </button>

      <span class="ml-auto hidden text-[13px] text-muted sm:inline">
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
          this.listenLabel = this.el.dataset.listenLabel || "Listen"
          this.stopLabel = this.el.dataset.stopLabel || "Stop"

          this.setSpeaking = (value) => {
            this.el.setAttribute("aria-pressed", String(value))
            if (this.label) this.label.textContent = value ? this.stopLabel : this.listenLabel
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
    <section id="what-happened" class="mt-9 scroll-mt-20">
      <h2 class="meta-mono text-signal-deep">
        {t(@locale, :what_happened)}
      </h2>
      <ol class="mt-4 divide-y divide-dashed divide-line">
        <li
          :for={{bullet, index} <- Enum.with_index(@topic.bullets, 1)}
          class="flex gap-4 py-4 first:pt-1 last:pb-0"
        >
          <span
            lang="en"
            class="mono-num mt-1 shrink-0 text-sm font-semibold text-signal"
          >
            {String.pad_leading(to_string(index), 2, "0")}
          </span>
          <p class="text-pretty text-[18px] leading-[1.75] text-ink thai-body">{bullet}</p>
        </li>
      </ol>
    </section>
    """
  end

  attr :topic, :map, required: true
  attr :locale, :string, default: "en"

  def why_it_matters(assigns) do
    ~H"""
    <section
      id="why-it-matters"
      class="mt-10 border-l-[3px] border-signal bg-paper-deep/75 px-5 py-5 sm:px-6 sm:py-6"
    >
      <h2 class="meta-mono text-signal-deep">
        {t(@locale, :why_it_matters)}
      </h2>
      <p class="mt-3 text-pretty text-[18px] leading-[1.75] text-ink thai-body">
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
      <h2 class="meta-mono text-signal-deep">
        {t(@locale, :words_to_know)}
      </h2>

      <dl class="mt-4 divide-y divide-dashed divide-line border-t border-dashed border-line">
        <div
          :for={term <- @topic.glossary_terms}
          class="flex flex-col gap-1 py-3.5 sm:flex-row sm:items-baseline sm:gap-6"
        >
          <dt class="shrink-0 font-display text-[17px] font-semibold text-ink sm:w-44">
            {term.term}
          </dt>
          <dd class="text-[16px] leading-[1.7] text-ink-soft thai-body">{term.definition}</dd>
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
      id="sources"
      class="mt-10 border-t border-line pt-6"
    >
      <h2 class="meta-mono text-muted">
        {t(@locale, :sources)}
      </h2>
      <p class="mt-2.5 text-[15px] leading-7 text-ink-soft">
        {t(@locale, :summary_note)}
        <a
          href={@topic.source_url}
          target="_blank"
          rel="noopener noreferrer"
          class="ml-1 inline-flex items-center gap-1 font-semibold text-ink underline decoration-signal decoration-1 underline-offset-4 transition hover:text-signal-deep"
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
    <section class="mt-10">
      <div class="news-double-rule mb-6" aria-hidden="true"></div>
      <div class="flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
        <p class="font-display text-2xl font-semibold leading-snug text-ink">
          {t(@locale, :today_end_line)}
        </p>
        <div class="flex flex-wrap items-center gap-3">
          <.link
            :if={@previous_topic}
            navigate={~p"/topics/#{@previous_topic.slug}"}
            class="inline-flex min-h-[42px] items-center gap-1.5 text-sm font-medium text-ink-soft underline decoration-line underline-offset-4 transition hover:text-ink hover:decoration-ink"
          >
            <.icon name="hero-arrow-left" class="size-3.5" />
            {t(@locale, :previous_brief)}
          </.link>
          <.link
            navigate={~p"/subscribe"}
            class="inline-flex min-h-11 items-center gap-2 rounded-full border border-card-strong bg-ink px-5 text-sm font-semibold text-paper btn-press hover:bg-signal hover:text-on-signal hover:border-signal"
          >
            {t(@locale, :get_by_email)} <.icon name="hero-arrow-right" class="size-3.5" />
          </.link>
        </div>
      </div>
    </section>
    """
  end

  attr :topic, :map, required: true
  attr :number, :integer, required: true
  attr :locale, :string, default: "en"

  def archive_row(assigns) do
    ~H"""
    <.link
      navigate={~p"/topics/#{@topic.slug}"}
      class="group grid grid-cols-[2rem_minmax(0,1fr)] items-baseline gap-x-3 gap-y-1 border-b border-dashed border-line px-2 py-4 transition-colors duration-150 hover:bg-surface/80 sm:grid-cols-[2.25rem_8.5rem_minmax(0,1fr)_auto] sm:items-center sm:gap-x-5 sm:px-3"
    >
      <span lang="en" class="mono-num text-xs font-medium text-muted group-hover:text-signal">
        {String.pad_leading(to_string(@number), 2, "0")}
      </span>

      <div class="flex min-w-0 flex-col gap-1 sm:contents">
        <div class="flex items-center justify-between gap-2 sm:contents">
          <time
            datetime={Date.to_iso8601(@topic.published_on)}
            class="meta-mono text-muted"
          >
            {Locale.format_date(@locale, @topic.published_on)}
          </time>
          <span class="meta-mono text-muted sm:hidden">
            {Locale.reading_time(@locale, @topic.read_seconds)}
          </span>
        </div>

        <div class="min-w-0">
          <div class="flex items-center gap-1.5">
            <.category_dot category={@topic.category} />
            <span class="meta-mono text-muted">{Locale.category(@locale, @topic.category)}</span>
          </div>
          <h2 class="mt-0.5 font-display text-[20px] font-semibold leading-snug text-ink transition-colors group-hover:text-signal sm:text-[22px]">
            {@topic.title}
          </h2>
        </div>

        <span class="meta-mono hidden text-muted sm:block sm:text-right">
          {Locale.reading_time(@locale, @topic.read_seconds)}
        </span>
      </div>
    </.link>
    """
  end
end
