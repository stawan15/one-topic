defmodule OneTopic.Newsletter do
  @moduledoc """
  Builds and sends the confirmation email and the daily brief.

  Every subscriber stores a language. When no topic is given, the daily send
  picks the latest brief for each language and only emails subscribers of that
  language.
  """

  import Swoosh.Email

  alias OneTopic.{Mailer, News}
  alias OneTopic.News.{Subscriber, Topic}
  alias OneTopicWeb.Locale

  def deliver_confirmation(%Subscriber{} = subscriber) do
    locale = Locale.normalize(subscriber.locale)
    confirm_url = url("/confirm/#{subscriber.confirmation_token}")
    unsubscribe_url = url("/unsubscribe/#{subscriber.unsubscribe_token}")

    email =
      new()
      |> to(subscriber.email)
      |> from({"One Topic", mail_from()})
      |> subject(Locale.t(locale, :email_confirm_subject))
      |> text_body(confirmation_text(confirm_url, locale))
      |> html_body(confirmation_html(confirm_url, unsubscribe_url, locale))

    Mailer.deliver(email)
  end

  def send_daily(topic \\ nil)

  def send_daily(%Topic{} = topic) do
    {:ok, send_to(topic, News.list_confirmed_subscribers(topic.locale))}
  end

  def send_daily(nil) do
    results =
      News.locales()
      |> Enum.map(fn locale ->
        case News.get_today_topic(locale) do
          nil -> nil
          topic -> send_to(topic, News.list_confirmed_subscribers(locale))
        end
      end)
      |> Enum.reject(&is_nil/1)

    case results do
      [] -> {:error, :no_topic}
      results -> {:ok, summarize(results)}
    end
  end

  defp send_to(%Topic{} = topic, subscribers) do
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

    %{
      sent: Enum.count(results, &match?({:ok, :sent}, &1)),
      already_sent: Enum.count(results, &match?({:ok, :already_sent}, &1)),
      errors: for({:error, reason} <- results, do: reason)
    }
  end

  defp summarize(results) do
    %{
      sent: Enum.sum(Enum.map(results, & &1.sent)),
      already_sent: Enum.sum(Enum.map(results, & &1.already_sent)),
      errors: Enum.flat_map(results, & &1.errors)
    }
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
    locale = Locale.normalize(topic.locale)
    online_url = url("/topics/#{topic.slug}")
    unsubscribe_url = url("/unsubscribe/#{subscriber.unsubscribe_token}")

    new()
    |> to(subscriber.email)
    |> from({"One Topic", mail_from()})
    |> subject(Locale.t(locale, :email_daily_subject, %{title: topic.title}))
    |> text_body(daily_text(topic, online_url, unsubscribe_url, locale))
    |> html_body(daily_html(topic, online_url, unsubscribe_url, locale))
  end

  defp confirmation_text(confirm_url, locale) do
    """
    One Topic
    #{Locale.t(locale, :email_text_tagline)}

    #{Locale.t(locale, :email_text_confirm)}
    #{confirm_url}

    #{Locale.t(locale, :email_text_ignore)}
    """
  end

  defp confirmation_html(confirm_url, unsubscribe_url, locale) do
    """
    <!DOCTYPE html>
    <html lang="#{locale}">
      <body style="margin:0;padding:0;background:#faf7f2;color:#1e1b16;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI','Noto Sans Thai','Thonburi',sans-serif;">
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#faf7f2;">
          <tr>
            <td align="center" style="padding:32px 16px;">
              <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:560px;background:#ffffff;border:1px solid #e5ddd0;border-radius:24px;">
                <tr>
                  <td style="padding:36px 32px;">
                    <p style="margin:0 0 10px;font-size:11px;font-weight:700;letter-spacing:.18em;text-transform:uppercase;color:#c2410c;">One Topic</p>
                    <h1 style="margin:0;font-family:Georgia,'Times New Roman','Noto Serif Thai','Thonburi',serif;font-size:32px;line-height:1.25;font-weight:600;">#{h(Locale.t(locale, :email_confirm_heading))}</h1>
                    <p style="margin:18px 0 0;font-size:16px;line-height:1.7;color:#6f685d;">#{h(Locale.t(locale, :email_confirm_body))}</p>
                    <p style="margin:28px 0 0;">
                      <a href="#{h(confirm_url)}" style="display:inline-block;background:#1e1b16;color:#faf7f2;text-decoration:none;font-size:15px;font-weight:600;padding:14px 22px;border-radius:999px;">#{h(Locale.t(locale, :email_confirm_button))}</a>
                    </p>
                    <p style="margin:24px 0 0;font-size:13px;line-height:1.7;color:#6f685d;">#{h(Locale.t(locale, :email_confirm_fallback))}<br><span style="word-break:break-all;color:#1e1b16;">#{h(confirm_url)}</span></p>
                    <p style="margin:24px 0 0;font-size:12px;line-height:1.7;color:#8a8378;">#{h(Locale.t(locale, :email_confirm_ignore))} <a href="#{h(unsubscribe_url)}" style="color:#6f685d;">#{h(Locale.t(locale, :email_unsubscribe))}</a>.</p>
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

  defp daily_text(topic, online_url, unsubscribe_url, locale) do
    bullets = Enum.map_join(topic.bullets, "\n", &"• #{&1}")

    words =
      case topic.glossary_terms do
        [] ->
          ""

        terms ->
          "\n\n#{Locale.t(locale, :email_words_to_know)}\n" <>
            Enum.map_join(terms, "\n", &"#{&1.term}: #{&1.definition}")
      end

    source =
      if topic.source_url do
        "\n\n#{Locale.t(locale, :email_read_original, %{source: topic.source_name})} (#{topic.source_url})"
      else
        ""
      end

    """
    One Topic · #{Locale.format_date(locale, topic.published_on)}

    #{topic.title}

    #{topic.summary}

    #{Locale.t(locale, :email_what_happened)}
    #{bullets}

    #{Locale.t(locale, :email_why_it_matters)}
    #{topic.why_matters}#{words}#{source}

    #{Locale.t(locale, :email_read_online)}: #{online_url}
    #{Locale.t(locale, :email_unsubscribe)}: #{unsubscribe_url}
    """
  end

  defp daily_html(topic, online_url, unsubscribe_url, locale) do
    bullets =
      Enum.map_join(topic.bullets, "", fn bullet ->
        """
        <li style="margin:0 0 12px;padding-left:4px;font-size:16px;line-height:1.7;">#{h(bullet)}</li>
        """
      end)

    words =
      case topic.glossary_terms do
        [] ->
          ""

        terms ->
          """
          <h2 style="margin:28px 0 8px;font-size:11px;font-weight:700;letter-spacing:.18em;text-transform:uppercase;color:#c2410c;">#{h(Locale.t(locale, :email_words_to_know))}</h2>
          <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
            #{Enum.map_join(terms, "", fn term -> """
              <tr>
                <td style="padding:10px 0;border-top:1px solid #eee7dc;vertical-align:top;width:34%;font-size:14px;font-weight:600;">#{h(term.term)}</td>
                <td style="padding:10px 0;border-top:1px solid #eee7dc;font-size:14px;line-height:1.7;color:#6f685d;">#{h(term.definition)}</td>
              </tr>
            """ end)}
          </table>
          """
      end

    source =
      if topic.source_url do
        """
        <p style="margin:28px 0 0;font-size:13px;line-height:1.7;color:#6f685d;">
          #{h(Locale.t(locale, :email_source_note))}
          <a href="#{h(topic.source_url)}" style="color:#1e1b16;font-weight:600;">#{h(Locale.t(locale, :email_read_original, %{source: topic.source_name}))}</a>.
        </p>
        """
      else
        ""
      end

    """
    <!DOCTYPE html>
    <html lang="#{locale}">
      <body style="margin:0;padding:0;background:#faf7f2;color:#1e1b16;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI','Noto Sans Thai','Thonburi',sans-serif;">
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#faf7f2;">
          <tr>
            <td align="center" style="padding:32px 16px;">
              <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:600px;background:#ffffff;border:1px solid #e5ddd0;border-radius:24px;">
                <tr>
                  <td style="padding:36px 32px;">
                    <p style="margin:0 0 10px;font-size:11px;font-weight:700;letter-spacing:.18em;text-transform:uppercase;color:#c2410c;">
                      One Topic · #{h(Locale.format_date(locale, topic.published_on))}
                    </p>
                    <h1 style="margin:0;font-family:Georgia,'Times New Roman','Noto Serif Thai','Thonburi',serif;font-size:34px;line-height:1.2;font-weight:600;">#{h(topic.title)}</h1>
                    <p style="margin:18px 0 0;font-size:18px;line-height:1.7;color:#6f685d;">#{h(topic.summary)}</p>

                    <h2 style="margin:30px 0 10px;font-size:11px;font-weight:700;letter-spacing:.18em;text-transform:uppercase;color:#c2410c;">#{h(Locale.t(locale, :email_what_happened))}</h2>
                    <ul style="margin:0;padding-left:20px;">
                      #{bullets}
                    </ul>

                    <h2 style="margin:30px 0 10px;font-size:11px;font-weight:700;letter-spacing:.18em;text-transform:uppercase;color:#c2410c;">#{h(Locale.t(locale, :email_why_it_matters))}</h2>
                    <p style="margin:0;font-size:16px;line-height:1.75;">#{h(topic.why_matters)}</p>

                    #{words}
                    #{source}

                    <p style="margin:30px 0 0;">
                      <a href="#{h(online_url)}" style="display:inline-block;background:#1e1b16;color:#faf7f2;text-decoration:none;font-size:14px;font-weight:600;padding:12px 20px;border-radius:999px;">#{h(Locale.t(locale, :email_read_online))}</a>
                    </p>
                  </td>
                </tr>
                <tr>
                  <td style="padding:0 32px 32px;">
                    <p style="margin:0;font-size:12px;line-height:1.7;color:#8a8378;">
                      #{h(Locale.t(locale, :email_daily_footer))}
                      <a href="#{h(unsubscribe_url)}" style="color:#6f685d;">#{h(Locale.t(locale, :email_unsubscribe))}</a>.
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

  defp h(value) do
    value
    |> to_string()
    |> Plug.HTML.html_escape()
  end
end
