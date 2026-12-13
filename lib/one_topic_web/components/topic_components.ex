defmodule OneTopicWeb.TopicComponents do
  @moduledoc """
  The reading experience: one topic, three sections, no distractions.
  """

  use OneTopicWeb, :html

  attr :topic, :map, required: true
  attr :mode, :atom, default: :full
  attr :previous_topic, :map, default: nil

  def brief(assigns) do
    ~H"""
    <article id="brief" class="animate-rise">
      <.topic_header topic={@topic} />
      <.summary topic={@topic} />
      <.brief_controls topic={@topic} mode={@mode} />
      <.what_happened topic={@topic} />
      <.why_it_matters :if={@mode == :full} topic={@topic} />
      <.glossary :if={@mode == :full} topic={@topic} />
      <.sources topic={@topic} />
      <.end_card topic={@topic} previous_topic={@previous_topic} />

      <div id="brief-listen-text" class="sr-only" aria-hidden="true">
        <p>{@topic.title}</p>
        <p>{@topic.summary}</p>
        <p>What happened.</p>
        <p :for={bullet <- @topic.bullets}>{bullet}</p>
        <%= if @mode == :full do %>
          <p>Why it matters.</p>
          <p>{@topic.why_matters}</p>
          <p :if={@topic.glossary_terms != []}>Words to know.</p>
          <p :for={term <- @topic.glossary_terms}>{term.term}: {term.definition}</p>
        <% end %>
      </div>
    </article>
    """
  end

  attr :topic, :map, required: true

  def topic_header(assigns) do
    ~H"""
    <header class="animate-rise">
      <div class="flex flex-wrap items-center gap-x-3 gap-y-1.5 text-[11px] font-semibold uppercase tracking-[0.18em] text-muted">
        <span class="text-accent">{@topic.category}</span>
        <span class="size-1 rounded-full bg-line"></span>
        <time datetime={Date.to_iso8601(@topic.published_on)}>
          {format_date(@topic.published_on)}
        </time>
        <span class="size-1 rounded-full bg-line"></span>
        <span>{reading_time(@topic.read_seconds)}</span>
        <span class="size-1 rounded-full bg-line"></span>
        <span>{@topic.level} English</span>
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
          1 min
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
          3 min
        </button>
      </div>

      <button
        id="listen-button"
        type="button"
        phx-hook=".Listen"
        data-listen-text="brief-listen-text"
        aria-pressed="false"
        class="inline-flex items-center gap-2 rounded-full border border-line bg-white/60 px-4 py-2 text-xs font-semibold text-ink transition hover:border-accent/40 hover:bg-white"
      >
        <span data-listen-icon class="contents">
          <.icon name="hero-speaker-wave" class="size-4" />
        </span>
        <span data-listen-label>Listen</span>
      </button>

      <span class="ml-auto hidden text-xs text-muted sm:inline">
        <%= if @mode == :quick do %>
          Summary and 3 bullets.
        <% else %>
          Full brief: context, words, and sources.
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

          this.setSpeaking = (value) => {
            this.el.setAttribute("aria-pressed", String(value))
            if (this.label) this.label.textContent = value ? "Stop" : "Listen"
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
            utterance.lang = "en-US"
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

  def what_happened(assigns) do
    ~H"""
    <section id="what-happened" class="mt-10 border-t border-line pt-7">
      <h2 class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">
        What happened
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

  def why_it_matters(assigns) do
    ~H"""
    <section id="why-it-matters" class="mt-10 border-t border-line pt-7">
      <h2 class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">
        Why it matters
      </h2>
      <p class="mt-4 max-w-3xl text-pretty text-lg leading-8 text-ink/85">
        {@topic.why_matters}
      </p>
    </section>
    """
  end

  attr :topic, :map, required: true

  def glossary(assigns) do
    ~H"""
    <section
      :if={@topic.glossary_terms != []}
      id="words-to-know"
      class="mt-10 border-t border-line pt-7"
    >
      <h2 class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">
        Words to know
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

  def sources(assigns) do
    ~H"""
    <section
      :if={@topic.source_url}
      class="mt-10 border-t border-line pt-7"
    >
      <h2 class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">Sources</h2>
      <p class="mt-3 max-w-2xl text-sm leading-6 text-muted">
        This is a short summary, not the full article.
        <a
          href={@topic.source_url}
          target="_blank"
          rel="noopener noreferrer"
          class="inline-flex items-center gap-1 font-medium text-ink underline decoration-accent/40 underline-offset-4 transition hover:decoration-accent"
        >
          Read the original at {@topic.source_name || "the source"}
          <.icon name="hero-arrow-up-right" class="size-3.5" />
        </a>
      </p>
    </section>
    """
  end

  attr :topic, :map, required: true
  attr :previous_topic, :map, default: nil

  def end_card(assigns) do
    ~H"""
    <section class="mt-12 rounded-3xl border border-line bg-white/65 p-6 sm:p-8">
      <div class="flex flex-col gap-5 sm:flex-row sm:items-center sm:justify-between">
        <div>
          <p class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">
            That's the brief
          </p>
          <p class="mt-2 max-w-md text-lg leading-7 text-ink">
            You're done. One topic is enough.
          </p>
        </div>
        <div class="flex flex-wrap gap-2">
          <.link
            :if={@previous_topic}
            navigate={~p"/topics/#{@previous_topic.slug}"}
            class="inline-flex items-center gap-2 rounded-full border border-line bg-white/70 px-4 py-2.5 text-sm font-semibold text-ink transition hover:border-accent/40 hover:bg-white"
          >
            Previous brief <.icon name="hero-arrow-left" class="size-3.5" />
          </.link>
          <.link
            navigate={~p"/subscribe"}
            class="inline-flex items-center gap-2 rounded-full bg-ink px-4 py-2.5 text-sm font-semibold text-paper transition hover:bg-accent"
          >
            Get it by email <.icon name="hero-envelope" class="size-3.5" />
          </.link>
        </div>
      </div>
    </section>
    """
  end

  attr :topic, :map, required: true

  def archive_card(assigns) do
    ~H"""
    <.link
      navigate={~p"/topics/#{@topic.slug}"}
      class="group block rounded-3xl border border-line bg-white/55 p-5 transition hover:border-accent/30 hover:bg-white sm:p-6"
    >
      <div class="flex flex-wrap items-center gap-x-3 gap-y-1 text-[11px] font-semibold uppercase tracking-[0.16em] text-muted">
        <span class="text-accent">{@topic.category}</span>
        <span class="size-1 rounded-full bg-line"></span>
        <time datetime={Date.to_iso8601(@topic.published_on)}>
          {format_date(@topic.published_on)}
        </time>
        <span class="size-1 rounded-full bg-line"></span>
        <span>{reading_time(@topic.read_seconds)}</span>
      </div>
      <h2 class="mt-3 font-serif text-2xl font-semibold leading-snug tracking-tight text-ink transition group-hover:text-accent sm:text-3xl">
        {@topic.title}
      </h2>
      <p class="mt-2 text-base leading-7 text-muted">{@topic.summary}</p>
      <span class="mt-4 inline-flex items-center gap-1 text-sm font-semibold text-ink">
        Read the brief
        <.icon
          name="hero-arrow-right"
          class="size-3.5 transition-transform group-hover:translate-x-0.5"
        />
      </span>
    </.link>
    """
  end

  defp format_date(%Date{} = date), do: Calendar.strftime(date, "%A, %d %B %Y")

  defp reading_time(seconds) when seconds < 120, do: "#{seconds} sec read"
  defp reading_time(seconds), do: "#{max(1, round(seconds / 60))} min read"
end
