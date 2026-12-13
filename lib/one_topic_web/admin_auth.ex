defmodule OneTopicWeb.AdminAuth do
  @moduledoc """
  A small gate for the admin area.

  Set `ADMIN_USER` and `ADMIN_PASSWORD` in production. The defaults are only
  for local development.
  """

  import Plug.Conn

  def init(opts), do: opts

  def call(conn, _opts) do
    config = Application.get_env(:one_topic, :admin_auth, [])

    case Plug.BasicAuth.basic_auth(conn,
           username: config[:username] || "admin",
           password: config[:password] || "admin"
         ) do
      %{halted: true} = conn -> conn
      conn -> put_session(conn, :admin, true)
    end
  end

  def on_mount(:default, _params, session, socket) do
    if session["admin"] == true do
      {:cont, socket}
    else
      {:halt, Phoenix.LiveView.redirect(socket, to: "/")}
    end
  end
end
