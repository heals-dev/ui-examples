defmodule Orders.DemoModel do
  @moduledoc """
  A stand-in model that knows a few phrases, so the example runs with no
  model server: "hide the failed orders", "show the failed orders", "call
  it <title>", "totals first", "hide the note". It answers the way a model
  must (JSON patches), and everything it says goes through the same checks
  a real model's answer does. Set HEALS_UI_MODEL_URL for a real one.
  """
  @behaviour AgentKit.Model

  @impl true
  def chat(messages, _tools, _opts) do
    # The request is the first fenced block of the last message.
    request =
      messages |> List.last() |> Map.fetch!(:content) |> String.split("\n") |> Enum.at(2, "")

    {patches, note} = answer(String.downcase(request), request)
    text = Jason.encode!(%{patches: patches, note: note})
    {:ok, %{text: text, tool_calls: [], usage: %{input: 0, output: 0}}}
  end

  defp answer(r, original) do
    cond do
      r =~ ~r/hide .*failed/ ->
        {[%{op: "hide", target: "orders.failed"}], "Hid the failed orders."}

      r =~ ~r/show .*failed/ ->
        {[%{op: "show", target: "orders.failed"}], "Showing the failed orders."}

      r =~ ~r/hide .*note/ ->
        {[%{op: "hide", target: "orders.note"}], "Hid the note."}

      r =~ ~r/totals (first|on top|up)/ ->
        {[%{op: "move", target: "orders.totals", before: "orders.failed"}], "Totals first."}

      m = Regex.run(~r/call it (.+)/i, original) ->
        {[%{op: "set_text", target: "orders.title", text: String.trim(Enum.at(m, 1))}],
         "Renamed the heading."}

      true ->
        {[],
         "The demo model knows: hide/show the failed orders, hide the note, totals first, call it <title>."}
    end
  end
end
