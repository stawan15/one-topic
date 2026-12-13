defmodule OneTopicWeb.PageController do
  use OneTopicWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
