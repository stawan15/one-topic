defmodule OneTopicWeb.Plugs.Locale do
  @moduledoc """
  Reads the language choice from the session cookie and exposes it as
  `conn.assigns.locale`.

  On a first visit, a browser that asks for Thai in `Accept-Language` gets the
  Thai site. The choice is then stored in the session, so the language switch
  keeps working across pages.
  """

  import Plug.Conn

  alias OneTopicWeb.Locale

  def init(opts), do: opts

  def call(conn, _opts) do
    case get_session(conn, "locale") do
      nil ->
        locale = preferred_locale(conn)

        conn
        |> put_session("locale", locale)
        |> assign(:locale, locale)

      locale ->
        assign(conn, :locale, Locale.normalize(locale))
    end
  end

  defp preferred_locale(conn) do
    conn
    |> get_req_header("accept-language")
    |> List.first()
    |> case do
      nil ->
        "en"

      header ->
        header
        |> String.split(",")
        |> List.first()
        |> to_string()
        |> String.trim()
        |> String.downcase()
        |> then(fn language ->
          if String.starts_with?(language, "th"), do: "th", else: "en"
        end)
    end
  end
end
