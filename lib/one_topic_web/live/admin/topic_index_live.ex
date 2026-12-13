defmodule OneTopicWeb.Admin.TopicIndexLive do
  use OneTopicWeb, :live_view

  alias OneTopic.News
  alias OneTopic.News.BriefGenerator
  alias OneTopic.Newsletter
  alias OneTopicWeb.Locale

  @impl true
  def mount(_params, session, socket) do
    {:ok,
     socket
     |> assign(:locale, Locale.from_session(session))
     |> assign(:page_title, "Admin · Topics")
     |> assign(:page_description, "Write, preview, and publish the daily brief.")
     |> assign(:active, :admin)
     |> assign(:ai_generating, false)
     |> assign(:ai_model, BriefGenerator.model())
     |> stream(:topics, News.list_topics())}
  end

  @impl true
  def handle_event("publish", %{"id" => id}, socket) do
    topic = News.get_topic!(id)

    case News.update_status(topic, :published) do
      {:ok, _topic} ->
        {:noreply,
         socket
         |> stream_insert(:topics, News.get_topic!(id))
         |> put_flash(:info, "Published: #{topic.title}")}

      {:error, _changeset} ->
        {:noreply,
         put_flash(
           socket,
           :error,
           "Add the summary, 3 bullets, and why-it-matters before publishing."
         )}
    end
  end

  def handle_event("unpublish", %{"id" => id}, socket) do
    topic = News.get_topic!(id)

    case News.update_status(topic, :draft) do
      {:ok, _topic} ->
        {:noreply,
         socket
         |> stream_insert(:topics, News.get_topic!(id))
         |> put_flash(:info, "Moved to draft: #{topic.title}")}

      {:error, _changeset} ->
        {:noreply, put_flash(socket, :error, "Could not unpublish this topic.")}
    end
  end

  def handle_event("delete", %{"id" => id}, socket) do
    topic = News.get_topic!(id)

    case News.delete_topic(topic) do
      {:ok, _topic} ->
        {:noreply,
         socket
         |> stream_delete(:topics, topic)
         |> put_flash(:info, "Deleted: #{topic.title}")}

      {:error, _changeset} ->
        {:noreply, put_flash(socket, :error, "Could not delete this topic.")}
    end
  end

  def handle_event("send_daily", _params, socket) do
    case Newsletter.send_daily() do
      {:ok, %{sent: sent, already_sent: already_sent, errors: errors}} ->
        message = "Sent #{sent} emails. #{already_sent} already had today's brief."
        message = if errors == [], do: message, else: message <> " #{length(errors)} failed."

        {:noreply, put_flash(socket, :info, message)}

      {:error, :no_topic} ->
        {:noreply, put_flash(socket, :error, "Publish today's brief first.")}
    end
  end

  def handle_event("ai_generate", _params, socket) do
    locale = socket.assigns.locale

    {:noreply,
     socket
     |> assign(:ai_generating, true)
     |> start_async(:ai_generate, fn -> BriefGenerator.pick_and_generate(locale) end)}
  end

  @impl true
  def handle_async(:ai_generate, {:ok, {:ok, topic}}, socket) do
    {:noreply,
     socket
     |> assign(:ai_generating, false)
     |> stream_insert(:topics, topic, at: 0)
     |> put_flash(:info, "AI drafted (#{socket.assigns.ai_model}): #{topic.title}")}
  end

  def handle_async(:ai_generate, {:ok, {:error, :missing_api_key}}, socket) do
    {:noreply,
     socket
     |> assign(:ai_generating, false)
     |> put_flash(
       :error,
       "No OpenCode Go API key configured yet. Add it in Admin → AI settings (or set OPENCODE_API_KEY)."
     )}
  end

  def handle_async(:ai_generate, {:ok, {:error, :no_articles}}, socket) do
    {:noreply,
     socket
     |> assign(:ai_generating, false)
     |> put_flash(:error, "No recent headlines yet. Fetch latest news in Candidates first.")}
  end

  def handle_async(:ai_generate, {:ok, {:error, reason}}, socket) do
    {:noreply,
     socket
     |> assign(:ai_generating, false)
     |> put_flash(:error, "AI generation failed: #{inspect(reason)}")}
  end

  def handle_async(:ai_generate, {:exit, reason}, socket) do
    {:noreply,
     socket
     |> assign(:ai_generating, false)
     |> put_flash(:error, "AI generation failed: #{inspect(reason)}")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} active={@active} locale={@locale}>
      <div class="flex flex-wrap items-end justify-between gap-4">
        <div>
          <p class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">Admin</p>
          <h1 class="mt-2 font-serif text-4xl font-semibold tracking-tight text-ink">Topics</h1>
          <p class="mt-2 text-sm leading-6 text-muted">
            Pick a story, write the brief, and publish it.
          </p>
        </div>
        <div class="flex flex-wrap gap-2">
          <button
            id="ai-generate-brief-btn"
            type="button"
            phx-click="ai_generate"
            disabled={@ai_generating}
            title={"OpenCode Go · #{@ai_model}"}
            class="inline-flex items-center gap-2 rounded-full border border-card-strong bg-signal px-4 py-2.5 text-sm font-semibold text-on-signal transition hover:opacity-90 disabled:opacity-60"
          >
            <.icon
              name={if @ai_generating, do: "hero-arrow-path", else: "hero-sparkles"}
              class={["size-4", @ai_generating && "animate-spin"]}
            />
            {if @ai_generating, do: "Drafting...", else: "AI generate brief"}
          </button>
          <.link
            navigate={~p"/admin/candidates"}
            class="inline-flex items-center gap-2 rounded-full border border-line bg-surface px-4 py-2.5 text-sm font-semibold text-ink transition hover:border-accent/40 hover:bg-paper-deep"
          >
            <.icon name="hero-newspaper" class="size-4" /> Candidates
          </.link>
          <.link
            navigate={~p"/admin/settings"}
            class="inline-flex items-center gap-2 rounded-full border border-line bg-surface px-4 py-2.5 text-sm font-semibold text-ink transition hover:border-accent/40 hover:bg-paper-deep"
          >
            <.icon name="hero-cog-6-tooth" class="size-4" /> AI settings
          </.link>
          <button
            type="button"
            phx-click="send_daily"
            data-confirm="Send today's brief to every confirmed subscriber?"
            class="inline-flex items-center gap-2 rounded-full border border-line bg-surface px-4 py-2.5 text-sm font-semibold text-ink transition hover:border-accent/40 hover:bg-paper-deep"
          >
            <.icon name="hero-paper-airplane" class="size-4" /> Send email
          </button>
          <.link
            navigate={~p"/admin/topics/new"}
            class="inline-flex items-center gap-2 rounded-full bg-ink px-4 py-2.5 text-sm font-semibold text-paper transition hover:bg-accent"
          >
            <.icon name="hero-plus" class="size-4" /> New topic
          </.link>
        </div>
      </div>

      <div id="admin-topics" phx-update="stream" class="mt-8 grid gap-3">
        <div
          :for={{id, topic} <- @streams.topics}
          id={id}
          class="rounded-3xl border border-line bg-surface p-5 sm:p-6"
        >
          <div class="flex flex-wrap items-start justify-between gap-4">
            <div class="min-w-0">
              <div class="flex flex-wrap items-center gap-2 text-[11px] font-semibold uppercase tracking-[0.16em] text-muted">
                <span class="text-accent">{topic.category}</span>
                <span class="size-1 rounded-full bg-line"></span>
                <time datetime={Date.to_iso8601(topic.published_on)}>
                  {Calendar.strftime(topic.published_on, "%d %b %Y")}
                </time>
                <span class="size-1 rounded-full bg-line"></span>
                <span class={[
                  "rounded-full px-2 py-0.5",
                  topic.status == :published && "bg-emerald-100 text-emerald-800",
                  topic.status == :draft && "bg-amber-100 text-amber-800"
                ]}>
                  {topic.status}
                </span>
                <span class="rounded-full bg-paper-deep px-2 py-0.5">
                  {if topic.locale == "th", do: "ไทย", else: "EN"}
                </span>
              </div>
              <p class="mt-2 font-serif text-2xl font-semibold leading-snug text-ink">
                {topic.title}
              </p>
              <p class="mt-1 line-clamp-2 text-sm leading-6 text-muted">{topic.summary}</p>
            </div>

            <div class="flex flex-wrap gap-2">
              <.link
                :if={topic.status == :published}
                navigate={~p"/topics/#{topic.slug}"}
                class="rounded-full border border-line bg-surface px-3.5 py-2 text-xs font-semibold text-ink transition hover:border-accent/40 hover:bg-paper-deep"
              >
                View
              </.link>
              <.link
                navigate={~p"/admin/topics/#{topic.id}/edit"}
                class="rounded-full border border-line bg-surface px-3.5 py-2 text-xs font-semibold text-ink transition hover:border-accent/40 hover:bg-paper-deep"
              >
                Edit
              </.link>
              <button
                :if={topic.status == :draft}
                type="button"
                phx-click="publish"
                phx-value-id={topic.id}
                class="rounded-full bg-ink px-3.5 py-2 text-xs font-semibold text-paper transition hover:bg-accent"
              >
                Publish
              </button>
              <button
                :if={topic.status == :published}
                type="button"
                phx-click="unpublish"
                phx-value-id={topic.id}
                class="rounded-full border border-line bg-surface px-3.5 py-2 text-xs font-semibold text-muted transition hover:border-amber-300 hover:text-ink"
              >
                Unpublish
              </button>
              <button
                type="button"
                phx-click="delete"
                phx-value-id={topic.id}
                data-confirm="Delete this topic?"
                class="rounded-full px-3.5 py-2 text-xs font-semibold text-red-700 transition hover:bg-red-50"
              >
                Delete
              </button>
            </div>
          </div>
        </div>

        <div
          id="admin-topics-empty"
          class="hidden rounded-3xl border border-dashed border-line p-8 text-center text-muted only:block"
        >
          No topics yet. <.link
            navigate={~p"/admin/topics/new"}
            class="font-semibold text-accent hover:text-ink"
          >Create the first one</.link>.
        </div>
      </div>
    </Layouts.app>
    """
  end
end
