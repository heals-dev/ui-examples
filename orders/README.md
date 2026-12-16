# orders

An orders page in a plain Plug app (Bandit, no Phoenix), changed by its
users through heals UI.

    mix deps.get && mix run --no-halt
    open http://127.0.0.1:4100

Sign in as one of the demo users (no passwords; the server listens on
127.0.0.1 only):

| User | Team | Try |
|---|---|---|
| ann, bob | ops | "hide the failed orders" for me, kept; then "call it Orders to chase" for my team: it waits for olga |
| cid | none | sees only changes for everyone |
| olga | owner | `/owner`: approves or rejects what waits; bob's open page changes at once |

## The model

No model server is needed: `Orders.DemoModel` knows a few phrases ("hide
the failed orders", "show the failed orders", "hide the note", "totals
first", "call it <title>") and answers as a model must, through the same
checks. For a real model, any OpenAI-compatible server:

    HEALS_UI_MODEL_URL=http://127.0.0.1:11434/v1 HEALS_UI_MODEL=qwen2.5:7b mix run --no-halt

(`HEALS_UI_MODEL_KEY_FILE`: a file holding the key, for a hosted model.)

## What to look at

- `lib/orders/ui.ex`: the surface, what users may change (elements by
  `data-ui-id`, and the operations on each), and the policy.
- `lib/orders/router.ex`: the app signs users in and hands who they are to
  `HealsUI.Socket` (only from this origin) and `HealsUI.Owner` (only for
  olga); `/out` ends the session's changes.
- `priv/static/app.js`: `connect`, `ask`, `undo` from the SDK the library
  serves at `/heals-ui.js`.
- `test/orders_test.exs`: the whole loop over a real WebSocket.

Changes are kept in memory here: they go when the app stops. An app keeps
them in its database with `HealsUI.Store.Ecto`.
