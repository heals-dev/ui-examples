defmodule Orders.Router do
  @moduledoc """
  The demo app. Its sign-in is a stand-in (pick a user; no passwords):
  what matters is that the app, not the library, decides who the user is
  and hands that to `HealsUI.Socket` and `HealsUI.Owner`.

  Users: ann and bob (team ops), cid (no team); olga owns the app.
  """
  use Plug.Router

  @users %{
    "ann" => ["ops"],
    "bob" => ["ops"],
    "cid" => [],
    "olga" => []
  }
  @owner "olga"
  @csp "default-src 'none'; script-src 'self'; style-src 'self'; connect-src 'self'; " <>
         "base-uri 'none'; form-action 'self'; frame-ancestors 'none'"

  plug(:put_secret_key_base)

  plug(Plug.Session,
    store: :cookie,
    key: "_orders",
    signing_salt: "orders-demo",
    same_site: "Lax",
    http_only: true
  )

  plug(:fetch_session)
  plug(:headers)
  plug(:match)
  plug(:dispatch)

  # A demo's key: random per boot (Orders.Application), so sessions end on restart.
  defp put_secret_key_base(conn, _),
    do: put_in(conn.secret_key_base, Application.fetch_env!(:orders, :secret_key_base))

  defp headers(conn, _) do
    conn
    |> put_resp_header("content-security-policy", @csp)
    |> put_resp_header("x-content-type-options", "nosniff")
  end

  get "/" do
    case user(conn) do
      nil -> conn |> put_resp_content_type("text/html") |> send_resp(200, sign_in())
      _ -> send_file(conn, 200, static("index.html"))
    end
  end

  get "/as/:name" do
    if Map.has_key?(@users, name) do
      conn
      |> configure_session(renew: true)
      |> put_session(:user, name)
      |> put_session(:sid, Base.url_encode64(:crypto.strong_rand_bytes(16), padding: false))
      |> redirect(if(name == @owner, do: "/owner", else: "/"))
    else
      send_resp(conn, 404, "")
    end
  end

  get "/out" do
    if sid = get_session(conn, :sid), do: HealsUI.Log.end_session(sid)
    conn |> configure_session(drop: true) |> redirect("/")
  end

  get "/me" do
    case user(conn) do
      nil -> send_resp(conn, 401, "")
      u -> json(conn, %{user: u, teams: @users[u]})
    end
  end

  get("/app.js",
    do: conn |> put_resp_content_type("text/javascript") |> send_file(200, static("app.js"))
  )

  get("/app.css",
    do: conn |> put_resp_content_type("text/css") |> send_file(200, static("app.css"))
  )

  get("/heals-ui.js", to: HealsUI.JS)

  # The page's socket: only for a signed-in user, and only from this
  # origin (a browser sends the cookie on a cross-site WebSocket too).
  get "/ui" do
    with u when is_binary(u) <- user(conn),
         true <- same_origin?(conn) do
      conn
      |> WebSockAdapter.upgrade(
        HealsUI.Socket,
        %{
          user: u,
          teams: @users[u],
          session: get_session(conn, :sid),
          config: Orders.UI.config()
        },
        timeout: 120_000
      )
      |> halt()
    else
      _ -> send_resp(conn, 403, "")
    end
  end

  forward("/owner", to: HealsUI.Owner, init_opts: [owner: &__MODULE__.owner/1])

  match(_, do: send_resp(conn, 404, ""))

  @doc "Who owns the app: the owner's screen asks."
  def owner(conn) do
    case user(conn) do
      @owner -> {:ok, @owner}
      _ -> :error
    end
  end

  defp user(conn) do
    u = get_session(conn, :user)
    if Map.has_key?(@users, u || ""), do: u
  end

  defp same_origin?(conn) do
    case get_req_header(conn, "origin") do
      [origin] -> origin == own_origin(conn)
      _ -> false
    end
  end

  defp own_origin(conn) do
    default? = {conn.scheme, conn.port} in [{:http, 80}, {:https, 443}]
    "#{conn.scheme}://#{conn.host}" <> if(default?, do: "", else: ":#{conn.port}")
  end

  defp static(name), do: Application.app_dir(:orders, ["priv", "static", name])

  defp redirect(conn, to),
    do: conn |> put_resp_header("location", to) |> send_resp(303, "")

  defp json(conn, body),
    do: conn |> put_resp_content_type("application/json") |> send_resp(200, Jason.encode!(body))

  defp sign_in do
    links =
      Enum.map_join(@users, "", fn {u, teams} ->
        role = if u == @owner, do: "owner", else: Enum.join(teams, ", ")
        ~s(<li><a href="/as/#{u}">#{u}</a> #{role}</li>)
      end)

    """
    <!doctype html><html lang="en"><head><meta charset="utf-8"><title>Orders</title>
    <link rel="stylesheet" href="/app.css"></head><body><main>
    <h1>Sign in as</h1><ul>#{links}</ul>
    <p>A demo: no passwords. ann and bob share the team ops; olga owns the app.</p>
    </main></body></html>
    """
  end
end
