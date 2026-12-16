#!/usr/bin/env bash
# The checks CI runs, for each example (or those given): tools/ci.sh orders
set -euo pipefail
cd "$(dirname "$0")/.."

examples=("$@")
[ ${#examples[@]} -eq 0 ] && examples=(orders)

for e in "${examples[@]}"; do
  echo "==> $e"
  (
    cd "$e"
    mix deps.get
    mix format --check-formatted
    mix compile --warnings-as-errors --force
    mix credo --strict
    mix test --warnings-as-errors
  )
done
