defmodule OneTopicWeb.HealthController do
  use OneTopicWeb, :controller

  def index(conn, _params) do
    text(conn, "ok")
  end
end
