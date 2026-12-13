defmodule OneTopicWeb.Admin.SettingsLive do
  use OneTopicWeb, :live_view

  alias OneTopic.News
  alias OneTopic.News.{AISetting, Autopilot, BriefGenerator}
  alias OneTopicWeb.Locale

  @impl true
  def mount(_params, session, socket) do
    locale = Locale.from_session(session)
    setting = News.get_ai_setting()

    if connected?(socket) do
      Phoenix.PubSub.subscribe(OneTopic.PubSub, Autopilot.pubsub_topic())
    end

    {:ok,
     socket
     |> assign(:locale, locale)
     |> assign(:page_title, "Admin · AI Settings")
     |> assign(:page_description, "Configure OpenCode Go API key, endpoint, and model.")
     |> assign(:active, :admin)
     |> assign(:presets, AISetting.preset_models())
     |> assign(:testing, false)
     |> assign(:autopilot, Autopilot.status())
     |> assign_setting_state(setting)}
  end

  @impl true
  def handle_event("validate", %{"ai_setting" => params}, socket) do
    changeset =
      socket.assigns.setting
      |> News.change_ai_setting(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(changeset))}
  end

  def handle_event("pick_model", %{"model" => model}, socket) do
    params = %{
      "base_url" =>
        Phoenix.HTML.Form.input_value(socket.assigns.form, :base_url) ||
          socket.assigns.setting.base_url,
      "model" => model,
      "api_key" => Phoenix.HTML.Form.input_value(socket.assigns.form, :api_key) || "",
      "auto_publish" => Phoenix.HTML.Form.input_value(socket.assigns.form, :auto_publish)
    }

    changeset = News.change_ai_setting(socket.assigns.setting, params)

    {:noreply, assign(socket, :form, to_form(changeset))}
  end

  def handle_event("save", %{"ai_setting" => params}, socket) do
    case News.save_ai_setting(params) do
      {:ok, setting} ->
        flash_msg =
          if Autopilot.active?() do
            Autopilot.run_now()

            "Saved AI settings (#{setting.model}). Autopilot is preparing today's brief automatically."
          else
            "Saved AI settings (#{setting.model})."
          end

        {:noreply,
         socket
         |> assign_setting_state(setting)
         |> assign(:autopilot, Autopilot.status())
         |> put_flash(:info, flash_msg)}

      {:error, changeset} ->
        scrubbed = %{changeset | data: scrub_setting(changeset.data)}
        {:noreply, assign(socket, :form, to_form(scrubbed, action: :update))}
    end
  end

  def handle_event("run_autopilot", _params, socket) do
    if Autopilot.active?() do
      Autopilot.run_now()

      {:noreply,
       socket
       |> assign(:autopilot, %{socket.assigns.autopilot | running?: true, last_error: nil})
       |> put_flash(:info, "Autopilot started — checking fresh headlines and today's brief.")}
    else
      {:noreply,
       put_flash(
         socket,
         :error,
         "Save an API key and keep Autopilot enabled before running."
       )}
    end
  end

  def handle_event("test_connection", _params, socket) do
    {:noreply,
     socket
     |> assign(:testing, true)
     |> start_async(:test_connection, fn -> BriefGenerator.test_connection() end)}
  end

  @impl true
  def handle_info({:autopilot_status, _status}, socket) do
    {:noreply, assign(socket, :autopilot, Autopilot.status())}
  end

  def handle_info({:brief_published, topic}, socket) do
    {:noreply,
     socket
     |> assign(:autopilot, Autopilot.status())
     |> put_flash(:info, "Autopilot published (#{String.upcase(topic.locale)}): #{topic.title}")}
  end

  @impl true
  def handle_async(:test_connection, {:ok, {:ok, model}}, socket) do
    {:noreply,
     socket
     |> assign(:testing, false)
     |> put_flash(:info, "Connection OK — OpenCode Go responded with #{model}.")}
  end

  def handle_async(:test_connection, {:ok, {:error, :missing_api_key}}, socket) do
    {:noreply,
     socket
     |> assign(:testing, false)
     |> put_flash(:error, "Save an OpenCode Go API key first before testing.")}
  end

  def handle_async(:test_connection, {:ok, {:error, {:http_error, status, msg}}}, socket) do
    {:noreply,
     socket
     |> assign(:testing, false)
     |> put_flash(:error, "API returned HTTP #{status}: #{msg}")}
  end

  def handle_async(:test_connection, {:ok, {:error, reason}}, socket) do
    {:noreply,
     socket
     |> assign(:testing, false)
     |> put_flash(:error, "Connection failed: #{inspect(reason)}")}
  end

  def handle_async(:test_connection, {:exit, reason}, socket) do
    {:noreply,
     socket
     |> assign(:testing, false)
     |> put_flash(:error, "Connection failed: #{inspect(reason)}")}
  end

  defp assign_setting_state(socket, setting) do
    safe = scrub_setting(setting)

    socket
    |> assign(:setting, safe)
    |> assign(:saved_masked_key, AISetting.masked_api_key(setting))
    |> assign(:status, BriefGenerator.status())
    |> assign(:form, form_for_setting(safe))
  end

  defp scrub_setting(%AISetting{} = setting) do
    # Never keep or echo the stored plaintext API key in LiveView assigns or form DOM.
    %AISetting{setting | api_key: nil}
  end

  defp form_for_setting(safe_setting) do
    safe_setting
    |> News.change_ai_setting(%{})
    |> Ecto.Changeset.put_change(:clear_api_key, false)
    |> to_form()
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} active={@active} locale={@locale}>
      <div class="mx-auto max-w-3xl">
        <div class="flex flex-wrap items-start justify-between gap-4">
          <div>
            <p class="meta-mono text-signal-deep">Admin</p>
            <h1 class="mt-2 font-display text-3xl font-semibold text-ink sm:text-4xl">
              AI Brief Settings
            </h1>
            <p class="mt-2 text-sm leading-6 text-muted">
              Configure OpenCode Go API credentials and model used by AI draft and daily brief
              generation.
            </p>
          </div>

          <.link
            navigate={~p"/admin"}
            class="inline-flex items-center gap-2 rounded-full border border-line bg-surface px-4 py-2.5 text-sm font-semibold text-ink transition hover:border-ink/50 hover:bg-paper-deep"
          >
            <.icon name="hero-arrow-left" class="size-4" /> Topics
          </.link>
        </div>

        <%!-- Current effective status summary --%>
        <div
          id="ai-settings-status"
          class="mt-6 flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-line bg-surface px-5 py-4"
        >
          <div class="flex items-center gap-3">
            <span
              class={[
                "size-2.5 shrink-0 rounded-full",
                if(@status.configured?, do: "bg-mint", else: "bg-signal")
              ]}
              aria-hidden="true"
            >
            </span>
            <div class="text-sm">
              <%= cond do %>
                <% @status.source == :database -> %>
                  <p class="font-semibold text-ink">
                    API key saved in Admin (<span class="mono-num">{@status.masked_key}</span>)
                  </p>
                <% @status.source == :env -> %>
                  <p class="font-semibold text-ink">
                    Using environment variable (<span class="mono-num">{@status.masked_key}</span>)
                  </p>
                <% true -> %>
                  <p class="font-semibold text-ink">API key not configured</p>
              <% end %>
              <p class="mono-num mt-0.5 text-xs text-muted">
                {@status.model} · {@status.base_url}
              </p>
            </div>
          </div>

          <div class="flex flex-wrap items-center gap-2">
            <button
              id="test-ai-connection-btn"
              type="button"
              phx-click="test_connection"
              disabled={@testing}
              class="inline-flex min-h-[40px] items-center gap-2 rounded-full border border-line bg-paper px-4 text-xs font-semibold text-ink transition hover:border-ink disabled:opacity-60"
            >
              <.icon
                name={if @testing, do: "hero-arrow-path", else: "hero-signal"}
                class={["size-4", @testing && "animate-spin"]}
              />
              {if @testing, do: "Testing...", else: "Test connection"}
            </button>
            <button
              id="run-autopilot-btn"
              type="button"
              phx-click="run_autopilot"
              disabled={@autopilot.running? or not (@status.configured? and @status.auto_publish?)}
              class="inline-flex min-h-[40px] items-center gap-2 rounded-full border border-line bg-paper px-4 text-xs font-semibold text-ink transition hover:border-ink disabled:opacity-50"
            >
              <.icon
                name={if @autopilot.running?, do: "hero-arrow-path", else: "hero-bolt"}
                class={["size-4", @autopilot.running? && "animate-spin"]}
              />
              {if @autopilot.running?, do: "Running...", else: "Run autopilot now"}
            </button>
          </div>
        </div>

        <div
          id="autopilot-status"
          class="mt-3 flex flex-wrap items-center justify-between gap-2 rounded-2xl border border-line bg-surface/70 px-5 py-3 text-xs text-ink-soft"
        >
          <div class="flex items-center gap-2.5">
            <span
              class={[
                "size-2 shrink-0 rounded-full",
                cond do
                  @autopilot.running? -> "animate-pulse bg-mint"
                  @status.configured? and @status.auto_publish? -> "bg-mint"
                  true -> "bg-muted"
                end
              ]}
              aria-hidden="true"
            >
            </span>
            <span>
              <%= cond do %>
                <% @autopilot.running? -> %>
                  Autopilot is fetching headlines & publishing today's brief...
                <% @status.configured? and @status.auto_publish? -> %>
                  Autopilot active — refreshes RSS & auto-publishes today's TH + EN brief every day.
                <% not @status.auto_publish? -> %>
                  Autopilot paused — briefs must be drafted and published manually.
                <% true -> %>
                  Autopilot ready — save an API key below to enable hands-free daily briefs.
              <% end %>
            </span>
          </div>
          <span :if={@autopilot.last_error} class="mono-num text-signal-deep">
            Last error: {inspect(@autopilot.last_error)}
          </span>
        </div>

        <.form
          for={@form}
          id="ai-settings-form"
          phx-change="validate"
          phx-submit="save"
          class="mt-6 rounded-3xl border border-line bg-surface p-5 sm:p-8"
        >
          <.input
            field={@form[:api_key]}
            type="password"
            label="OpenCode Go API Key"
            placeholder={
              if @saved_masked_key,
                do: "Saved (#{@saved_masked_key}) — leave blank to keep current key",
                else: "Paste your OpenCode Go API key"
            }
            autocomplete="off"
          />

          <div :if={@saved_masked_key} class="-mt-2 mb-5">
            <.input
              field={@form[:clear_api_key]}
              type="checkbox"
              label="Remove saved API key from database (fall back to OPENCODE_API_KEY env var)"
            />
          </div>

          <.input
            field={@form[:base_url]}
            type="url"
            label="API Base URL"
            placeholder="https://opencode.ai/inference/go/openai/v1"
            required
          />

          <.input
            field={@form[:model]}
            type="text"
            label="Model ID"
            placeholder="deepseek-v4.1-flash"
            required
          />

          <div class="-mt-2 mb-6">
            <p class="mb-2 text-xs font-medium text-muted">Quick presets (OpenCode Go):</p>
            <div class="flex flex-wrap gap-2">
              <button
                :for={{model_id, label} <- @presets}
                id={"preset-model-#{model_id}"}
                type="button"
                phx-click="pick_model"
                phx-value-model={model_id}
                title={label}
                class="rounded-full border border-line bg-paper px-3 py-1.5 font-mono text-xs text-ink-soft transition hover:border-ink hover:text-ink"
              >
                {model_id}
              </button>
            </div>
          </div>

          <div class="mb-5 rounded-2xl border border-line bg-paper/60 px-4 py-3">
            <.input
              field={@form[:auto_publish]}
              type="checkbox"
              label="Autopilot: automatically fetch news and publish today's Thai + English brief every day (no manual approval needed)"
            />
          </div>

          <p class="text-xs leading-5 text-muted">
            Settings saved here take effect immediately for both the Admin AI buttons and
            <code class="mono-num">mix one_topic.generate_brief</code>
            without restarting the server. For DeepSeek models on OpenCode Go, make sure
            <strong class="font-semibold text-ink">Settings › Privacy › Regions</strong>
            is set to <strong class="font-semibold text-ink">Global</strong>
            in your OpenCode Console.
          </p>

          <div class="mt-6 flex flex-wrap items-center gap-3">
            <.button type="submit" variant="signal">
              Save settings <.icon name="hero-check" class="size-4" />
            </.button>
            <.link
              navigate={~p"/admin"}
              class="rounded-full px-4 py-2.5 text-sm font-semibold text-muted transition hover:bg-paper-deep hover:text-ink"
            >
              Cancel
            </.link>
          </div>
        </.form>
      </div>
    </Layouts.app>
    """
  end
end
