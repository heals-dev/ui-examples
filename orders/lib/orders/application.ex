defmodule Orders.Application do
  @moduledoc false
  use Application

  @impl true
  def start(_type, _args) do
    unless Application.get_env(:orders, :secret_key_base),
      do:
        Application.put_env(
          :orders,
          :secret_key_base,
          Base.encode64(:crypto.strong_rand_bytes(64))
        )

    children = [
      {Bandit,
       plug: Orders.Router, ip: {127, 0, 0, 1}, port: Application.fetch_env!(:orders, :port)}
    ]

    Supervisor.start_link(children, strategy: :one_for_one, name: Orders.Supervisor)
  end
end
