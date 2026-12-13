defmodule OneTopic.News.AutopilotTest do
  use OneTopic.DataCase, async: false

  import OneTopic.NewsFixtures

  alias OneTopic.News
  alias OneTopic.News.Autopilot

  setup do
    Phoenix.PubSub.subscribe(OneTopic.PubSub, Autopilot.pubsub_topic())
    :ok
  end

  test "run_cycle skips cleanly when API key is not configured" do
    fetched = :counters.new(1, [])

    assert {:ok, :skipped_unconfigured} =
             Autopilot.run_cycle(fetch_fun: fn -> :counters.add(fetched, 1, 1) end)

    # Still refreshes stale RSS headlines even before an AI key is saved.
    assert :counters.get(fetched, 1) == 1
  end

  test "run_cycle skips when auto_publish is disabled" do
    {:ok, _} =
      News.save_ai_setting(%{
        "api_key" => "sk-test-autopilot-key",
        "base_url" => "https://opencode.ai/inference/go/openai/v1",
        "model" => "deepseek-v4.1-flash",
        "auto_publish" => "false"
      })

    assert {:ok, :skipped_disabled} =
             Autopilot.run_cycle(fetch_fun: fn -> :ok end)
  end

  test "run_cycle ignores About welcome seed, publishes TH & EN, prioritizes locale, and skips on rerun" do
    today = Date.utc_today()

    # Demo welcome topics should not block real daily news generation.
    topic_fixture(%{
      title: "Welcome to One Topic",
      category: "About",
      locale: "en",
      published_on: today
    })

    topic_fixture(%{
      title: "ยินดีต้อนรับสู่ One Topic",
      category: "About",
      locale: "th",
      published_on: today
    })

    {:ok, _} =
      News.save_ai_setting(%{
        "api_key" => "sk-test-autopilot-key",
        "base_url" => "https://opencode.ai/inference/go/openai/v1",
        "model" => "deepseek-v4.1-flash",
        "auto_publish" => "true"
      })

    parent = self()

    generate_fun = fn locale, opts ->
      assert opts[:publish] == true
      assert opts[:published_on] == today
      send(parent, {:generated_order, locale})

      topic =
        topic_fixture(%{
          title: "Auto brief #{locale}",
          category: "World",
          locale: locale,
          published_on: today,
          status: :published
        })

      {:ok, topic}
    end

    assert {:ok, %{created: created}} =
             Autopilot.run_cycle(
               today: today,
               preferred_locale: "en",
               fetch_fun: fn -> :ok end,
               generate_fun: generate_fun
             )

    assert Enum.map(created, &elem(&1, 0)) == ["en", "th"]

    assert_receive {:generated_order, "en"}
    assert_receive {:generated_order, "th"}
    assert_receive {:brief_published, %{locale: "en", title: "Auto brief en"}}
    assert_receive {:brief_published, %{locale: "th", title: "Auto brief th"}}

    # Second run on the same day makes zero API calls.
    assert {:ok, :already_published} =
             Autopilot.run_cycle(
               today: today,
               fetch_fun: fn -> :ok end,
               generate_fun: fn _locale, _opts ->
                 flunk("should not regenerate when today's real briefs already exist")
               end
             )
  end

  test "GenServer worker enforces error cooldown and resets on run_now" do
    parent = self()
    calls = :counters.new(1, [])

    runner = fn _opts ->
      count = :counters.get(calls, 1) + 1
      :counters.put(calls, 1, count)
      send(parent, {:runner_called, count})

      if count == 1 do
        {:error, :temporary_outage}
      else
        {:ok, :already_published}
      end
    end

    pid =
      start_supervised!(
        {Autopilot, name: nil, initial_delay_ms: :never, interval_ms: 0, runner: runner}
      )

    Autopilot.trigger(server: pid)
    assert_receive {:runner_called, 1}
    assert_receive {:autopilot_status, :running}
    assert_receive {:autopilot_status, {:error, :temporary_outage}}
    _ = :sys.get_state(pid)

    assert Autopilot.status(pid).last_error == :temporary_outage

    # Regular trigger during cooldown is ignored.
    Autopilot.trigger(server: pid)
    _ = :sys.get_state(pid)
    refute_receive {:runner_called, 2}, 50

    # run_now clears cooldown immediately.
    Autopilot.run_now(server: pid)
    assert_receive {:runner_called, 2}
    assert_receive {:autopilot_status, :idle}
    _ = :sys.get_state(pid)

    assert Autopilot.status(pid).last_error == nil
  end
end
