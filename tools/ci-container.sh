#!/usr/bin/env bash
# tools/ci.sh in the Elixir image heals-dev/app pins. Until heals_ui and
# heals_agent_kit are on Hex, the examples build against checkouts inside
# this repository: .deps/ui and .deps/agents (CI clones them there).
set -euo pipefail
cd "$(dirname "$0")/.."
image="public.ecr.aws/docker/library/elixir@sha256:f24f6348953c1e7d2df22cf33c8290f1471c759fa081d2f8f7d21e7556d8e396"
exec docker run --rm \
  -e MIX_ENV=test \
  -e HEALS_UI_PATH="${HEALS_UI_PATH-/work/.deps/ui}" \
  -e AGENT_KIT_PATH="${AGENT_KIT_PATH-/work/.deps/agents/agent_kit}" \
  -e MIX_HOME=/work/.ci/mix -e HEX_HOME=/work/.ci/hex \
  -v "$PWD:/work" -w /work \
  "$image" \
  bash -c 'mix local.hex --force --if-missing >/dev/null && mix local.rebar --force --if-missing >/dev/null && tools/ci.sh "$@"' ci "$@"
