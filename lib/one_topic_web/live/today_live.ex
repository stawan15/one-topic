defmodule OneTopicWeb.TodayLive do
  use OneTopicWeb, :live_view

  import OneTopicWeb.TopicComponents

  alias OneTopic.News
  alias OneTopic.News.Autopilot
  alias OneTopicWeb.Locale

  @impl true
  def mount(_params, session, socket) do
    locale = Locale.from_session(session)
    topic = News.get_today_topic(locale)
    previous_topic = topic && News.get_previous_topic(topic)
    topics = News.list_published_topics(locale)
    categories = topics |> Enum.map(& &1.category) |> Enum.uniq()
    needs_today_brief? = not News.has_real_published_brief_for_date?(locale)

    preparing_brief? =
      if connected?(socket) do
        Phoenix.PubSub.subscribe(OneTopic.PubSub, Autopilot.pubsub_topic())

        if needs_today_brief? and Autopilot.active?() do
          Autopilot.trigger(preferred_locale: locale)
          true
        else
          needs_today_brief? and Autopilot.status().running?
        end
      else
        false
      end

    {:ok,
     socket
     |> assign(:locale, locale)
     |> assign(:page_title, t(locale, :today_title))
     |> assign(:page_description, topic && topic.summary)
     |> assign(:active, :brief)
     |> assign(:topic, topic)
     |> assign(:previous_topic, previous_topic)
     |> assign(:preparing_brief?, preparing_brief?)
     |> assign(:mode, :full)
     |> assign(:selected_category, "all")
     |> assign(:categories, categories)
     |> assign(:total_count, length(topics))
     |> stream_configure(:topics, dom_id: fn %{topic: item} -> "topics-#{item.id}" end)
     |> stream(:topics, index_topics(topics))}
  end

  @impl true
  def handle_info({:brief_published, %{locale: locale}}, %{assigns: %{locale: locale}} = socket) do
    topic = News.get_today_topic(locale)
    previous_topic = topic && News.get_previous_topic(topic)
    all_topics = News.list_published_topics(locale)
    categories = all_topics |> Enum.map(& &1.category) |> Enum.uniq()
    visible_topics = filter_by_category(all_topics, socket.assigns.selected_category)

    {:noreply,
     socket
     |> assign(:topic, topic)
     |> assign(:previous_topic, previous_topic)
     |> assign(:page_description, topic && topic.summary)
     |> assign(:preparing_brief?, false)
     |> assign(:categories, categories)
     |> assign(:total_count, length(visible_topics))
     |> stream(:topics, index_topics(visible_topics), reset: true)}
  end

  def handle_info({:brief_published, _other_locale_topic}, socket) do
    {:noreply, socket}
  end

  def handle_info({:autopilot_status, :running}, socket) do
    needs_today_brief? = not News.has_real_published_brief_for_date?(socket.assigns.locale)
    {:noreply, assign(socket, :preparing_brief?, needs_today_brief?)}
  end

  def handle_info({:autopilot_status, _done}, socket) do
    {:noreply, assign(socket, :preparing_brief?, false)}
  end

  @impl true
  def handle_event("set_mode", %{"mode" => mode}, socket) when mode in ["quick", "full"] do
    {:noreply, assign(socket, :mode, if(mode == "quick", do: :quick, else: :full))}
  end

  def handle_event("set_mode", _params, socket), do: {:noreply, socket}

  def handle_event("filter_category", %{"category" => category}, socket) do
    topics =
      socket.assigns.locale
      |> News.list_published_topics()
      |> filter_by_category(category)

    {:noreply,
     socket
     |> assign(:selected_category, category)
     |> assign(:total_count, length(topics))
     |> stream(:topics, index_topics(topics), reset: true)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} active={@active} locale={@locale}>
      <div class="mx-auto max-w-[740px]">
        <%!-- Broadsheet dateline bar --%>
        <div class="mb-7 flex flex-wrap items-center justify-between gap-2 border-b border-line pb-3">
          <p class="meta-mono text-signal-deep">
            {t(@locale, :today_title)}
          </p>
          <.link
            navigate={~p"/"}
            class="inline-flex items-center gap-1.5 text-[13px] font-medium text-ink-soft transition hover:text-signal-deep"
          >
            <.icon name="hero-arrow-left" class="size-3.5" />
            <span>{t(@locale, :swipe_all_news)}</span>
          </.link>
        </div>

        <%!-- Live autopilot preparing notice (auto-hides once today's brief arrives) --%>
        <div
          :if={@preparing_brief?}
          id="brief-preparing-banner"
          role="status"
          aria-live="polite"
          class="mb-6 flex items-center gap-3 rounded-2xl border border-line bg-surface px-4 py-3 text-sm text-ink-soft"
        >
          <span class="size-2 shrink-0 animate-pulse rounded-full bg-mint" aria-hidden="true"></span>
          <span>{t(@locale, :brief_preparing)}</span>
        </div>

        <%= if @topic do %>
          <.brief
            topic={@topic}
            mode={@mode}
            previous_topic={@previous_topic}
            locale={@locale}
          />
        <% else %>
          <div class="py-10 text-center">
            <img
              src={~p"/images/art/editor-desk.jpg"}
              alt=""
              class="news-vignette mx-auto h-44 w-auto object-contain"
              width="310"
              height="176"
            />
            <h1 class="mt-4 font-display text-3xl font-semibold text-ink sm:text-4xl">
              {t(@locale, :no_brief_title)}
            </h1>
            <p class="mx-auto mt-3 max-w-md text-[17px] leading-7 text-ink-soft">
              {t(@locale, :no_brief_text)}
            </p>
            <div class="mt-6 flex flex-wrap justify-center gap-3">
              <.link
                navigate={~p"/"}
                class="inline-flex min-h-12 items-center gap-2 rounded-full border border-card-strong bg-signal px-6 text-sm font-semibold text-on-signal btn-press hover:opacity-90"
              >
                {t(@locale, :swipe_all_news)} <.icon name="hero-arrow-right" class="size-4" />
              </.link>
            </div>
          </div>
        <% end %>

        <%!-- Integrated Past Briefs Archive Index --%>
        <section id="brief-archive" class="mt-16 pt-2">
          <div class="news-double-rule mb-8" aria-hidden="true"></div>

          <div class="flex items-baseline justify-between gap-3">
            <div>
              <p class="meta-mono text-signal-deep">
                {t(@locale, :archive_index_label)} · {t(@locale, :archive_title)}
              </p>
              <h2 class="mt-1.5 font-display text-2xl font-semibold text-ink sm:text-3xl">
                {t(@locale, :archive_heading)}
              </h2>
            </div>
            <span lang="en" class="mono-num text-xs font-medium text-muted">
              {String.pad_leading(to_string(@total_count), 2, "0")}
            </span>
          </div>

          <div
            :if={@categories != []}
            class="mt-5 flex flex-wrap items-center gap-1.5"
            role="group"
            aria-label="Filter archive by category"
          >
            <button
              type="button"
              phx-click="filter_category"
              phx-value-category="all"
              aria-pressed={to_string(@selected_category == "all")}
              class={[
                "inline-flex min-h-[38px] items-center rounded-full border px-3.5 text-[13px] font-medium transition",
                if(@selected_category == "all",
                  do: "border-ink bg-ink font-semibold text-paper",
                  else: "border-line bg-surface/65 text-ink-soft hover:border-ink/50 hover:text-ink"
                )
              ]}
            >
              {t(@locale, :archive_all_categories)}
            </button>

            <button
              :for={category <- @categories}
              type="button"
              phx-click="filter_category"
              phx-value-category={category}
              aria-pressed={to_string(@selected_category == category)}
              class={[
                "inline-flex min-h-[38px] items-center gap-1.5 rounded-full border px-3.5 text-[13px] font-medium transition",
                category_chip_classes(@selected_category == category, category)
              ]}
            >
              <.category_dot category={category} />
              <span>{Locale.category(@locale, category)}</span>
            </button>
          </div>

          <div id="archive" phx-update="stream" class="mt-5 border-t border-line">
            <div :for={{id, entry} <- @streams.topics} id={id}>
              <.archive_row topic={entry.topic} number={entry.number} locale={@locale} />
            </div>

            <div
              id="archive-empty"
              class="hidden py-10 text-center text-muted only:block"
            >
              <p class="text-base text-ink-soft">{t(@locale, :archive_empty)}</p>
            </div>
          </div>
        </section>
      </div>
    </Layouts.app>
    """
  end

  defp filter_by_category(topics, "all"), do: topics

  defp filter_by_category(topics, category) do
    Enum.filter(topics, &(&1.category == category))
  end

  defp index_topics(topics) do
    topics
    |> Enum.with_index(1)
    |> Enum.map(fn {topic, number} -> %{topic: topic, number: number} end)
  end

  defp category_chip_classes(true, "Cyber"),
    do: "border-mint-ink/30 bg-mint font-semibold text-mint-ink"

  defp category_chip_classes(true, _category),
    do: "border-ink bg-ink font-semibold text-paper"

  defp category_chip_classes(false, _category),
    do: "border-line bg-surface/65 text-ink-soft hover:border-ink/50 hover:text-ink"
end
