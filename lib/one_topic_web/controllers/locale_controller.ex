defmodule OneTopicWeb.LocaleController do
  use OneTopicWeb, :controller

  alias OneTopicWeb.Locale

  def set(conn, %{"locale" => locale}) do
    conn
    |> put_session(:locale, Locale.normalize(locale))
    |> redirect(to: safe_referer(conn))
  end

  defp safe_referer(conn) do
    with [referer | _] <- get_req_header(conn, "referer"),
         %URI{scheme: scheme, host: host, path: path, query: query} <- URI.parse(referer),
         true <- scheme in ["http", "https"],
         true <- host in [nil, conn.host],
         true <- is_binary(path),
         true <- String.starts_with?(path, "/"),
         false <- String.starts_with?(path, "//") do
      if query, do: path <> "?" <> query, else: path
    else
      _ -> "/"
    end
  end
end
