defmodule OneTopic.News.Autopilot do
  @moduledoc """
  Background worker that keeps headlines fresh and automatically generates and
  publishes today's Thai and English 90-second briefs when OpenCode Go is
  configured and `auto_publish` is enabled.

  Broadcasts live updates over `OneTopic.PubSub` on `"briefs:updates"` so open
  `/brief` and `/admin/settings` tabs refresh automatically.
  """

  use GenServer
  require Logger

  alias OneTopic.News
  alias OneTopic.News.{BriefGenerator, Fetcher}

  @pubsub_topic "briefs:updates"
  @default_interval_ms :timer.minutes(30)
  @default_initial_delay_ms :timer.seconds(5)
  @fetch_stale_hours 3
  @error_cooldown_minutes 15
  @locales ~w(th en)

  def pubsub_topic, do: @pubsub_topic

  def enabled? do
    Application.get_env(:one_topic, :autopilot_enabled, true) == true
  end

  def active? do
    if enabled?() do
      status = BriefGenerator.status()
      status.configured? and status.auto_publish?
    else
      false
    end
  end

  def start_link(opts \\ []) do
    name = Keyword.get(opts, :name, __MODULE__)
    GenServer.start_link(__MODULE__, opts, name: name)
  end

  @doc """
  Triggers a background check if Autopilot is enabled (respects error cooldown).
  """
  def trigger(opts \\ []) when is_list(opts) do
    server = Keyword.get(opts, :server, __MODULE__)
    if server == __MODULE__, do: ensure_started()

    if pid = resolve_pid(server) do
      GenServer.cast(pid, {:trigger, opts})
    end

    :ok
  end

  @doc """
  Clears any error cooldown and immediately triggers a background run.
  """
  def run_now(opts \\ []) when is_list(opts) do
    server = Keyword.get(opts, :server, __MODULE__)
    if server == __MODULE__, do: ensure_started()

    if pid = resolve_pid(server) do
      GenServer.cast(pid, {:run_now, opts})
    end

    :ok
  end

  @doc """
  Returns the current live status of the Autopilot worker.
  """
  def status(server \\ __MODULE__) do
    if server == __MODULE__, do: ensure_started()

    case resolve_pid(server) do
      nil ->
        %{
          enabled?: enabled?(),
          active?: active?(),
          running?: false,
          last_run_at: nil,
          last_error: nil
        }

      pid ->
        GenServer.call(pid, :status)
    end
  catch
    :exit, _ ->
      %{
        enabled?: enabled?(),
        active?: active?(),
        running?: false,
        last_run_at: nil,
        last_error: nil
      }
  end

  @doc """
  Runs a single autopilot cycle synchronously. Exposed for direct testing.
  """
  def run_cycle(opts \\ []) do
    today = Keyword.get(opts, :today, Date.utc_today())

    locales =
      opts
      |> Keyword.get(:locales, @locales)
      |> prioritize_locale(Keyword.get(opts, :preferred_locale))

    fetch_fun = Keyword.get(opts, :fetch_fun, &Fetcher.fetch_all/0)
    generate_fun = Keyword.get(opts, :generate_fun, &BriefGenerator.pick_and_generate/2)

    maybe_refresh_rss(fetch_fun, Keyword.get(opts, :force_fetch, false))

    ai_status = BriefGenerator.status()

    cond do
      not ai_status.configured? ->
        {:ok, :skipped_unconfigured}

      not ai_status.auto_publish? ->
        {:ok, :skipped_disabled}

      true ->
        missing = Enum.reject(locales, &News.has_real_published_brief_for_date?(&1, today))

        if missing == [] do
          {:ok, :already_published}
        else
          generate_missing_briefs(missing, today, generate_fun)
        end
    end
  end

  ## GenServer callbacks

  @impl true
  def init(opts) do
    interval_ms = Keyword.get(opts, :interval_ms, @default_interval_ms)
    initial_delay_ms = Keyword.get(opts, :initial_delay_ms, @default_initial_delay_ms)
    runner = Keyword.get(opts, :runner, &__MODULE__.run_cycle/1)

    if is_integer(initial_delay_ms) and initial_delay_ms >= 0 do
      Process.send_after(self(), :tick, initial_delay_ms)
    end

    {:ok,
     %{
       running?: false,
       task_ref: nil,
       last_run_at: nil,
       last_error: nil,
       cooldown_until: nil,
       interval_ms: interval_ms,
       runner: runner
     }}
  end

  @impl true
  def handle_call(:status, _from, state) do
    reply = %{
      enabled?: enabled?(),
      active?: active?(),
      running?: state.running?,
      last_run_at: state.last_run_at,
      last_error: state.last_error
    }

    {:reply, reply, state}
  end

  @impl true
  def handle_cast({:trigger, opts}, state) do
    {:noreply, maybe_start_run(state, false, opts)}
  end

  def handle_cast({:run_now, opts}, state) do
    state = %{state | cooldown_until: nil, last_error: nil}
    {:noreply, maybe_start_run(state, true, opts)}
  end

  @impl true
  def handle_info(:tick, state) do
    if is_integer(state.interval_ms) and state.interval_ms > 0 do
      Process.send_after(self(), :tick, state.interval_ms)
    end

    {:noreply, maybe_start_run(state, false, [])}
  end

  def handle_info({ref, result}, %{task_ref: ref} = state) do
    Process.demonitor(ref, [:flush])
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    case result do
      {:error, reason} ->
        Logger.warning("OneTopic.News.Autopilot failed: #{inspect(reason)}")
        broadcast({:autopilot_status, {:error, reason}})

        {:noreply,
         %{
           state
           | running?: false,
             task_ref: nil,
             last_run_at: now,
             last_error: reason,
             cooldown_until: DateTime.add(now, @error_cooldown_minutes, :minute)
         }}

      _ok ->
        broadcast({:autopilot_status, :idle})

        {:noreply,
         %{
           state
           | running?: false,
             task_ref: nil,
             last_run_at: now,
             last_error: nil,
             cooldown_until: nil
         }}
    end
  end

  def handle_info({:DOWN, ref, :process, _pid, reason}, %{task_ref: ref} = state) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)
    Logger.warning("OneTopic.News.Autopilot task exited: #{inspect(reason)}")
    broadcast({:autopilot_status, {:error, reason}})

    {:noreply,
     %{
       state
       | running?: false,
         task_ref: nil,
         last_run_at: now,
         last_error: reason,
         cooldown_until: DateTime.add(now, @error_cooldown_minutes, :minute)
     }}
  end

  def handle_info(_msg, state), do: {:noreply, state}

  ## Internals

  defp maybe_start_run(%{running?: true} = state, _ignore_cooldown?, _opts), do: state

  defp maybe_start_run(state, ignore_cooldown?, opts) do
    if not ignore_cooldown? and in_cooldown?(state.cooldown_until) do
      state
    else
      runner = state.runner
      runner_opts = Keyword.take(opts, [:preferred_locale, :force_fetch])

      task =
        if Process.whereis(OneTopic.TaskSupervisor) do
          Task.Supervisor.async_nolink(OneTopic.TaskSupervisor, fn -> runner.(runner_opts) end)
        else
          Task.async(fn -> runner.(runner_opts) end)
        end

      broadcast({:autopilot_status, :running})
      %{state | running?: true, task_ref: task.ref}
    end
  end

  defp prioritize_locale(locales, nil), do: locales

  defp prioritize_locale(locales, preferred) do
    if preferred in locales do
      [preferred | List.delete(locales, preferred)]
    else
      locales
    end
  end

  defp in_cooldown?(nil), do: false

  defp in_cooldown?(%DateTime{} = until) do
    DateTime.compare(DateTime.utc_now(), until) == :lt
  end

  defp maybe_refresh_rss(fetch_fun, force?) do
    if force? or rss_stale?() do
      try do
        fetch_fun.()
      rescue
        error ->
          Logger.warning("Autopilot RSS refresh failed: #{Exception.message(error)}")
      end
    end
  end

  defp rss_stale? do
    case News.latest_article_fetched_at() do
      nil ->
        true

      %DateTime{} = fetched_at ->
        DateTime.diff(DateTime.utc_now(), fetched_at, :hour) >= @fetch_stale_hours
    end
  end

  defp generate_missing_briefs(locales, today, generate_fun) do
    session_id = "one-topic-auto-" <> Ecto.UUID.generate()

    results =
      Enum.map(locales, fn locale ->
        case generate_fun.(locale,
               publish: true,
               published_on: today,
               session_id: session_id
             ) do
          {:ok, topic} ->
            Logger.info("Autopilot published #{locale} brief: #{topic.title}")
            broadcast({:brief_published, topic})
            {:ok, locale, topic}

          {:error, reason} ->
            Logger.warning("Autopilot could not generate #{locale} brief: #{inspect(reason)}")
            {:error, locale, reason}
        end
      end)

    created = for {:ok, locale, topic} <- results, do: {locale, topic}
    errors = for {:error, locale, reason} <- results, do: {locale, reason}

    if errors == [] do
      {:ok, %{created: created}}
    else
      {:error, errors}
    end
  end

  defp broadcast(message) do
    if Process.whereis(OneTopic.PubSub) do
      Phoenix.PubSub.broadcast(OneTopic.PubSub, @pubsub_topic, message)
    end
  end

  defp ensure_started do
    if enabled?() and Process.whereis(__MODULE__) == nil and
         Process.whereis(OneTopic.Supervisor) != nil do
      if Process.whereis(OneTopic.TaskSupervisor) == nil do
        Supervisor.start_child(
          OneTopic.Supervisor,
          {Task.Supervisor, name: OneTopic.TaskSupervisor}
        )
      end

      Supervisor.start_child(OneTopic.Supervisor, __MODULE__)
    end

    :ok
  end

  defp resolve_pid(pid) when is_pid(pid), do: if(Process.alive?(pid), do: pid, else: nil)
  defp resolve_pid(name) when is_atom(name), do: Process.whereis(name)
end
