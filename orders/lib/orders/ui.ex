defmodule Orders.UI do
  @moduledoc """
  What the owner lets users change on the orders page, and the rules. Every
  element here carries the same `data-ui-id` in `priv/static/index.html`;
  nothing else on the page can be touched.
  """

  @surface HealsUI.Surface.new!(%{
             "orders.title" => %{label: "Page heading", ops: [:set_text]},
             "orders.note" => %{label: "Note under the heading", ops: [:set_text, :hide, :show]},
             "orders.failed" => %{label: "Failed orders panel", ops: [:hide, :show, :move]},
             "orders.totals" => %{label: "Totals panel", ops: [:hide, :show, :move]},
             "orders.list" => %{label: "All orders panel", ops: [:hide, :show, :move]}
           })

  @doc "The socket's config (`HealsUI.Socket`)."
  def config do
    [
      surface: @surface,
      model: Application.get_env(:orders, :model, {Orders.DemoModel, []}),
      # The default policy: yourself at once; your team or everyone, the owner decides.
      policy: HealsUI.Policy.new(),
      asks_per_minute: 20
    ]
  end
end
