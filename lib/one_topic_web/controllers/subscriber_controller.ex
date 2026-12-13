defmodule OneTopicWeb.SubscriberController do
  use OneTopicWeb, :controller

  alias OneTopic.News
  alias OneTopicWeb.Locale

  def confirm(conn, %{"token" => token}) do
    locale = Locale.normalize(get_session(conn, "locale"))

    case News.confirm_subscriber(token) do
      {:ok, _subscriber} ->
        conn
        |> put_flash(:info, Locale.t(locale, :confirm_success))
        |> redirect(to: ~p"/")

      {:error, :not_found} ->
        conn
        |> put_flash(:error, Locale.t(locale, :confirm_invalid))
        |> redirect(to: ~p"/subscribe")
    end
  end

  def unsubscribe(conn, %{"token" => token}) do
    locale = Locale.normalize(get_session(conn, "locale"))

    case News.unsubscribe(token) do
      {:ok, _subscriber} ->
        conn
        |> put_flash(:info, Locale.t(locale, :unsubscribe_success))
        |> redirect(to: ~p"/")

      {:error, :not_found} ->
        conn
        |> put_flash(:error, Locale.t(locale, :unsubscribe_invalid))
        |> redirect(to: ~p"/")
    end
  end
end
