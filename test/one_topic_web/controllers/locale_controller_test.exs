defmodule OneTopicWeb.LocaleControllerTest do
  use OneTopicWeb.ConnCase, async: true

  test "stores the language in the session and redirects home", %{conn: conn} do
    conn = get(conn, ~p"/locale/th")

    assert redirected_to(conn) == "/"
    assert get_session(conn, "locale") == "th"

    conn = get(conn, ~p"/locale/en")
    assert get_session(conn, "locale") == "en"
  end

  test "ignores unsupported languages", %{conn: conn} do
    conn = get(conn, ~p"/locale/fr")

    assert redirected_to(conn) == "/"
    assert get_session(conn, "locale") == "en"
  end

  test "uses Thai for Thai browsers on a first visit", %{conn: conn} do
    conn =
      conn
      |> put_req_header("accept-language", "th-TH,th;q=0.9,en;q=0.8")
      |> get(~p"/")

    assert html_response(conn, 200) =~ "เกิดอะไรขึ้นตอนนี้"
  end
end
