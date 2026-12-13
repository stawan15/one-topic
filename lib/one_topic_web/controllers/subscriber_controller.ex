defmodule OneTopicWeb.SubscriberController do
  use OneTopicWeb, :controller

  alias OneTopic.News

  def confirm(conn, %{"token" => token}) do
    case News.confirm_subscriber(token) do
      {:ok, _subscriber} ->
        conn
        |> put_flash(:info, "Your email is confirmed. See you tomorrow morning.")
        |> redirect(to: ~p"/")

      {:error, :not_found} ->
        conn
        |> put_flash(:error, "This confirmation link is not valid.")
        |> redirect(to: ~p"/subscribe")
    end
  end

  def unsubscribe(conn, %{"token" => token}) do
    case News.unsubscribe(token) do
      {:ok, _subscriber} ->
        conn
        |> put_flash(:info, "You have been unsubscribed.")
        |> redirect(to: ~p"/")

      {:error, :not_found} ->
        conn
        |> put_flash(:error, "This unsubscribe link is not valid.")
        |> redirect(to: ~p"/")
    end
  end
end
