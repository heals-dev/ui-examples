# heals UI examples

Apps built with [heals UI](https://github.com/heals-dev/ui): users change
the interface by asking an agent; the owner decides what may change, for
whom and for how long; every change can be undone.

| Example | What it shows |
|---|---|
| [`orders`](orders) | A plain Plug app (Bandit, no Phoenix): an orders page users change by asking, the owner's screen, saved and session changes, team changes waiting for the owner. Runs without a model server |

## Run one

    cd orders
    mix deps.get
    mix run --no-halt        # http://127.0.0.1:4100

Until `heals_ui` and `heals_agent_kit` are on Hex, point at checkouts:

    HEALS_UI_PATH=../../ui AGENT_KIT_PATH=../../agents/agent_kit mix deps.get

## Checks

    tools/ci-container.sh    # as CI; needs .deps/ui and .deps/agents until the Hex release

## Licence

Apache-2.0. Copyright 2026 milsiz LLC.
