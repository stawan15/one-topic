defmodule Mix.Tasks.OneTopic.SendDaily do
  use Mix.Task

  @shortdoc "Sends today's brief to confirmed subscribers"

  @moduledoc """
  Sends today's published brief to every confirmed subscriber.

      mix one_topic.send_daily

  Each subscriber gets a topic at most once. Run this from a scheduler each
  morning, after the editor publishes the brief.
  """

  @impl Mix.Task
  def run(_args) do
    Mix.Task.run("app.start")

    case OneTopic.Newsletter.send_daily() do
      {:ok, %{sent: sent, already_sent: already_sent, errors: errors}} ->
        IO.puts("Sent #{sent} daily emails. #{already_sent} already had this topic.")

        Enum.each(errors, fn reason ->
          IO.puts("  error: #{inspect(reason)}")
        end)

      {:error, :no_topic} ->
        IO.puts("No published topic found. Publish one first.")
    end
  end
end
