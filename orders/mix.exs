defmodule Orders.MixProject do
  use Mix.Project

  # An orders page whose users change it by asking, and whose owner decides
  # what sticks for others: heals_ui in a plain Plug app (Bandit, no
  # Phoenix). heals_ui comes from Hex, or from a checkout with HEALS_UI_PATH.
  def project do
    [
      app: :orders,
      version: "0.1.0",
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      deps: deps()
    ]
  end

  def application, do: [extra_applications: [:logger], mod: {Orders.Application, []}]

  defp deps do
    [
      heals_ui(),
      {:bandit, "~> 1.6"},
      {:websock_adapter, "~> 0.5"},
      {:mint_web_socket, "~> 1.0", only: :test},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false}
    ]
  end

  defp heals_ui do
    case System.get_env("HEALS_UI_PATH", "") do
      "" -> {:heals_ui, "~> 0.1"}
      path -> {:heals_ui, path: path}
    end
  end
end
