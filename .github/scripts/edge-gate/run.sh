#!/usr/bin/env bash
# Start Cribl Edge with the pack, then run each of the pack's check scripts in name order.
set -euo pipefail

bash "$(dirname "$0")/start-edge.sh"
for check in .github/scripts/edge-gate/*.sh; do
  echo "::group::$check"
  bash "$check"
  echo "::endgroup::"
done
