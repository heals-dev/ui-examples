defmodule OrdersTest do
  @moduledoc """
  The example end to end: a real Bandit server, a real WebSocket, the demo
  model; the owner approving through the owner's screen.
  """
  use ExUnit.Case, async: false
  import Plug.Test
  import Plug.Conn

  alias Mint.{HTTP, WebSocket}

  setup_all do
    {:ok, {_ip, port}} = ThousandIsland.listener_info(server())
    %{port: port}
  end

  defp server do
    {_, pid, _, _} =
      Orders.Supervisor
      |> Supervisor.which_children()
      |> Enum.find(&match?({{Bandit, _}, _, _, _}, &1)) ||
        Orders.Supervisor |> Supervisor.which_children() |> hd()

    pid
  end

  # Signs in through the app's own route; returns the session cookie.
  defp sign_in(user) do
    conn = Orders.Router.call(conn(:get, "/as/#{user}"), Orders.Router.init([]))
    assert conn.status == 303
    [cookie | _] = get_resp_header(conn, "set-cookie")
    cookie |> String.split(";") |> hd()
  end

  defp ws(port, cookie, origin \\ nil) do
    {:ok, conn} = HTTP.connect(:http, "127.0.0.1", port, protocols: [:http1])
    origin = origin || "http://127.0.0.1:#{port}"

    {:ok, conn, ref} =
      WebSocket.upgrade(:ws, conn, "/ui", [{"cookie", cookie}, {"origin", origin}])

    {conn, resp} = recv(conn, [])

    case resp do
      %{status: 101, headers: headers} ->
        {:ok, conn, websocket} = WebSocket.new(conn, ref, 101, headers)
        {:ok, %{conn: conn, ws: websocket, ref: ref, buf: []}}

      %{status: status} ->
        {:error, status}
    end
  end

  defp recv(conn, acc) do
    receive do
      message ->
        case WebSocket.stream(conn, message) do
          # Another (closed) connection's message.
          :unknown -> recv(conn, acc)
          {:ok, conn, responses} -> recv_more(conn, acc ++ responses)
        end
    after
      5_000 -> flunk("no upgrade reply")
    end
  end

  defp recv_more(conn, acc) do
    status =
      Enum.find_value(acc, fn
        {:status, _, s} -> s
        _ -> nil
      end)

    headers =
      Enum.find_value(acc, fn
        {:headers, _, h} -> h
        _ -> nil
      end)

    if status && (headers || status != 101) && Enum.any?(acc, &match?({:done, _}, &1)),
      do: {conn, %{status: status, headers: headers || []}},
      else: recv(conn, acc)
  end

  defp send_ws(c, map) do
    {:ok, ws, data} = WebSocket.encode(c.ws, {:text, Jason.encode!(map)})
    {:ok, conn} = WebSocket.stream_request_body(c.conn, c.ref, data)
    %{c | conn: conn, ws: ws}
  end

  defp frame(%{buf: [m | rest]} = c), do: {m, %{c | buf: rest}}

  defp frame(c) do
    receive do
      message ->
        case WebSocket.stream(c.conn, message) do
          :unknown ->
            frame(c)

          {:ok, conn, [{:data, _, data}]} ->
            {:ok, ws, texts} = WebSocket.decode(c.ws, data)
            frame(%{c | conn: conn, ws: ws, buf: for({:text, t} <- texts, do: Jason.decode!(t))})
        end
    after
      5_000 -> flunk("no frame")
    end
  end

  defp owner_post(path) do
    conn =
      conn(:post, path)
      |> put_req_header("cookie", sign_in("olga"))
      |> put_req_header("x-heals-ui", "1")

    Orders.Router.call(conn, Orders.Router.init([]))
  end

  test "ann hides the failed orders for herself; for her team it waits for olga", %{port: port} do
    {:ok, ann} = ws(port, sign_in("ann"))
    {%{"t" => "hello"}, ann} = frame(ann)

    ann = send_ws(ann, %{t: "ask", ref: 1, request: "hide the failed orders", lifetime: "saved"})
    # The asking page hears it applied (as its other pages do) and its result.
    {%{"t" => "apply"}, ann} = frame(ann)
    {%{"t" => "result", "change" => mine}, ann} = frame(ann)

    assert %{"state" => "applied", "patches" => [%{"op" => "hide", "target" => "orders.failed"}]} =
             mine

    # bob, same team, opens the page: ann's own change isn't his.
    {:ok, bob} = ws(port, sign_in("bob"))
    {%{"t" => "hello", "changes" => bobs}, bob} = frame(bob)
    refute Enum.any?(bobs, &(&1["id"] == mine["id"]))

    ann =
      send_ws(ann, %{
        t: "ask",
        ref: 2,
        request: "call it Orders to chase",
        audience: "team",
        scope: "ops",
        lifetime: "saved"
      })

    {%{"t" => "result", "change" => %{"state" => "pending", "id" => id}}, _ann} = frame(ann)

    # olga approves on her screen; bob's open page gets it at once.
    assert owner_post("/owner/changes/#{id}/approve").status == 200

    {%{"t" => "apply", "change" => %{"id" => ^id, "patches" => [%{"text" => "Orders to chase"}]}},
     _} = frame(bob)
  end

  test "the socket needs a signed-in user from this origin; the owner's screen needs olga", %{
    port: port
  } do
    assert {:error, 403} = ws(port, "_orders=forged")
    assert {:error, 403} = ws(port, sign_in("ann"), "https://evil.example")

    as_ann = conn(:get, "/owner/changes") |> put_req_header("cookie", sign_in("ann"))
    assert Orders.Router.call(as_ann, Orders.Router.init([])).status == 403
  end

  test "the page and the SDK are served" do
    page = conn(:get, "/") |> put_req_header("cookie", sign_in("cid")) |> Orders.Router.call([])
    assert page.resp_body =~ ~s(data-ui-id="orders.failed")

    assert Orders.Router.call(conn(:get, "/heals-ui.js"), []).resp_body =~
             "export function connect"

    assert Orders.Router.call(conn(:get, "/"), []).resp_body =~ "Sign in as"
  end
end
