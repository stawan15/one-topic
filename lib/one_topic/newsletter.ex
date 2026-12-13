defmodule OneTopic.Newsletter do
  @moduledoc """
  Builds and sends the confirmation email and the daily brief.
  """

  import Swoosh.Email

  alias OneTopic.{Mailer, News}
  alias OneTopic.News.{Subscriber, Topic}

  def deliver_confirmation(%Subscriber{} = subscriber) do
    confirm_url = url("/confirm/#{subscriber.confirmation_token}")
    unsubscribe_url = url("/unsubscribe/#{subscriber.unsubscribe_token}")

    email =
      new()
      |> to(subscriber.email)
      |> from({"One Topic", mail_from()})
      |> subject("Confirm your One Topic subscription")
      |> text_body(confirmation_text(confirm_url))
      |> html_body(confirmation_html(confirm_url, unsubscribe_url))

    Mailer.deliver(email)
  end

  def send_daily(topic \\ nil) do
    topic = topic || News.get_today_topic()

    if is_nil(topic) do
      {:error, :no_topic}
    else
      subscribers = News.list_confirmed_subscribers()

      results =
        subscribers
        |> Task.async_stream(
          fn subscriber -> deliver_daily(topic, subscriber) end,
          timeout: :infinity,
          max_concurrency: 5
        )
        |> Enum.map(fn
          {:ok, result} -> result
          {:exit, reason} -> {:error, reason}
        end)

      sent = Enum.count(results, &match?({:ok, :sent}, &1))
      already_sent = Enum.count(results, &match?({:ok, :already_sent}, &1))
      errors = for {:error, reason} <- results, do: reason

      {:ok, %{sent: sent, already_sent: already_sent, errors: errors}}
    end
  end

  defp deliver_daily(%Topic{} = topic, %Subscriber{} = subscriber) do
    if News.delivery_exists?(subscriber, topic) do
      {:ok, :already_sent}
    else
      email = daily_email(topic, subscriber)

      case Mailer.deliver(email) do
        {:ok, _email} ->
          _ = News.record_delivery(subscriber, topic)
          {:ok, :sent}

        {:error, reason} ->
          {:error, reason}
      end
    end
  end

  defp daily_email(topic, subscriber) do
    online_url = url("/topics/#{topic.slug}")
    unsubscribe_url = url("/unsubscribe/#{subscriber.unsubscribe_token}")

    new()
    |> to(subscriber.email)
    |> from({"One Topic", mail_from()})
    |> subject("Today: #{topic.title}")
    |> text_body(daily_text(topic, online_url, unsubscribe_url))
    |> html_body(daily_html(topic, online_url, unsubscribe_url))
  end

  defp confirmation_text(confirm_url) do
    """
    One Topic
    One important story a day. About 90 seconds.

    Confirm your email:
    #{confirm_url}

    If you did not ask for this, you can ignore this email.
    """
  end

  defp confirmation_html(confirm_url, unsubscribe_url) do
    """
    <!DOCTYPE html>
    <html>
      <body style="margin:0;padding:0;background:#faf7f2;color:#1e1b16;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',sans-serif;">
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#faf7f2;">
          <tr>
            <td align="center" style="padding:32px 16px;">
              <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:560px;background:#ffffff;border:1px solid #e5ddd0;border-radius:24px;">
                <tr>
                  <td style="padding:36px 32px;">
                    <p style="margin:0 0 10px;font-size:11px;font-weight:700;letter-spacing:.18em;text-transform:uppercase;color:#c2410c;">One Topic</p>
                    <h1 style="margin:0;font-family:Georgia,'Times New Roman',serif;font-size:32px;line-height:1.15;font-weight:600;">One story a day.<br>About 90 seconds.</h1>
                    <p style="margin:18px 0 0;font-size:16px;line-height:1.6;color:#6f685d;">Confirm your email address to get the daily brief. You can unsubscribe at any time.</p>
                    <p style="margin:28px 0 0;">
                      <a href="#{h(confirm_url)}" style="display:inline-block;background:#1e1b16;color:#faf7f2;text-decoration:none;font-size:15px;font-weight:600;padding:14px 22px;border-radius:999px;">Confirm my email</a>
                    </p>
                    <p style="margin:24px 0 0;font-size:13px;line-height:1.6;color:#6f685d;">If the button does not work, copy this link into your browser:<br><span style="word-break:break-all;color:#1e1b16;">#{h(confirm_url)}</span></p>
                    <p style="margin:24px 0 0;font-size:12px;line-height:1.6;color:#8a8378;">If you did not ask for this, ignore this email. You can also <a href="#{h(unsubscribe_url)}" style="color:#6f685d;">unsubscribe</a>.</p>
                  </td>
                </tr>
              </table>
            </td>
          </tr>
        </table>
      </body>
    </html>
    """
  end

  defp daily_text(topic, online_url, unsubscribe_url) do
    bullets = Enum.map_join(topic.bullets, "\n", &"• #{&1}")

    words =
      case topic.glossary_terms do
        [] ->
          ""

        terms ->
          "\n\nWords to know\n" <> Enum.map_join(terms, "\n", &"#{&1.term}: #{&1.definition}")
      end

    source =
      if topic.source_url do
        "\n\nSource: #{topic.source_name} (#{topic.source_url})"
      else
        ""
      end

    """
    One Topic · #{format_date(topic.published_on)}

    #{topic.title}

    #{topic.summary}

    What happened
    #{bullets}

    Why it matters
    #{topic.why_matters}#{words}#{source}

    Read online: #{online_url}
    Unsubscribe: #{unsubscribe_url}
    """
  end

  defp daily_html(topic, online_url, unsubscribe_url) do
    bullets =
      Enum.map_join(topic.bullets, "", fn bullet ->
        """
        <li style="margin:0 0 12px;padding-left:4px;font-size:16px;line-height:1.6;">#{h(bullet)}</li>
        """
      end)

    words =
      case topic.glossary_terms do
        [] ->
          ""

        terms ->
          """
          <h2 style="margin:28px 0 8px;font-size:11px;font-weight:700;letter-spacing:.18em;text-transform:uppercase;color:#c2410c;">Words to know</h2>
          <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
            #{Enum.map_join(terms, "", fn term -> """
              <tr>
                <td style="padding:10px 0;border-top:1px solid #eee7dc;vertical-align:top;width:34%;font-size:14px;font-weight:600;">#{h(term.term)}</td>
                <td style="padding:10px 0;border-top:1px solid #eee7dc;font-size:14px;line-height:1.6;color:#6f685d;">#{h(term.definition)}</td>
              </tr>
            """ end)}
          </table>
          """
      end

    source =
      if topic.source_url do
        """
        <p style="margin:28px 0 0;font-size:13px;line-height:1.6;color:#6f685d;">
          This is a short summary, not the full article.
          <a href="#{h(topic.source_url)}" style="color:#1e1b16;font-weight:600;">Read the original at #{h(topic.source_name)}</a>.
        </p>
        """
      else
        ""
      end

    """
    <!DOCTYPE html>
    <html>
      <body style="margin:0;padding:0;background:#faf7f2;color:#1e1b16;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',sans-serif;">
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#faf7f2;">
          <tr>
            <td align="center" style="padding:32px 16px;">
              <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:600px;background:#ffffff;border:1px solid #e5ddd0;border-radius:24px;">
                <tr>
                  <td style="padding:36px 32px;">
                    <p style="margin:0 0 10px;font-size:11px;font-weight:700;letter-spacing:.18em;text-transform:uppercase;color:#c2410c;">
                      One Topic · #{format_date(topic.published_on)}
                    </p>
                    <h1 style="margin:0;font-family:Georgia,'Times New Roman',serif;font-size:34px;line-height:1.12;font-weight:600;">#{h(topic.title)}</h1>
                    <p style="margin:18px 0 0;font-size:18px;line-height:1.6;color:#6f685d;">#{h(topic.summary)}</p>

                    <h2 style="margin:30px 0 10px;font-size:11px;font-weight:700;letter-spacing:.18em;text-transform:uppercase;color:#c2410c;">What happened</h2>
                    <ul style="margin:0;padding-left:20px;">
                      #{bullets}
                    </ul>

                    <h2 style="margin:30px 0 10px;font-size:11px;font-weight:700;letter-spacing:.18em;text-transform:uppercase;color:#c2410c;">Why it matters</h2>
                    <p style="margin:0;font-size:16px;line-height:1.7;">#{h(topic.why_matters)}</p>

                    #{words}
                    #{source}

                    <p style="margin:30px 0 0;">
                      <a href="#{h(online_url)}" style="display:inline-block;background:#1e1b16;color:#faf7f2;text-decoration:none;font-size:14px;font-weight:600;padding:12px 20px;border-radius:999px;">Read online</a>
                    </p>
                  </td>
                </tr>
                <tr>
                  <td style="padding:0 32px 32px;">
                    <p style="margin:0;font-size:12px;line-height:1.6;color:#8a8378;">
                      You get this email because you confirmed your address on One Topic.
                      <a href="#{h(unsubscribe_url)}" style="color:#6f685d;">Unsubscribe</a>.
                    </p>
                  </td>
                </tr>
              </table>
            </td>
          </tr>
        </table>
      </body>
    </html>
    """
  end

  defp mail_from do
    Application.get_env(:one_topic, :mail_from, "hello@one-topic.example")
  end

  defp url(path), do: OneTopicWeb.Endpoint.url() <> path

  defp format_date(date), do: Calendar.strftime(date, "%A, %d %B %Y")

  defp h(value) do
    value
    |> to_string()
    |> Plug.HTML.html_escape()
  end
end
