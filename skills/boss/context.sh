#!/usr/bin/env bash
# Context housekeeping for a Claude Code boss running in an hc terminal.
#
#   context.sh used                print this terminal's context use, from its status line
#   context.sh compact <ledger>    compact when this turn ends, then send a message to carry on
set -euo pipefail

me="${HC_TERMINAL_ID:?not running in an hc terminal}"
self="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"

case "${1:-}" in
  used)
    hc read "$me" | grep -oE '[0-9]+k/[0-9]+k \([0-9]+%\)' | tail -1
    ;;
  compact)
    ledger="${2:?usage: context.sh compact <ledger>}"
    # The helper must be waiting before compaction starts.
    hc run --bg --rm --no-notify --name "resume-$me" bash "$self" resume "$me" "$ledger" >/dev/null
    hc send "$me" "/compact Keep the boss role, the ledger path $ledger and every live builder's name." >/dev/null
    echo "Compaction queued. End your turn now."
    ;;
  resume)
    # A message sent before compaction finishes is read by the old turn, so wait for it.
    # Send even after a timeout, so the boss never stalls.
    hc wait "$2" --output 'Compacted (ctrl' --timeout 900 >/dev/null || true
    hc send "$2" "Compaction step over. Reread the boss skill and the ledger at $3, then carry on."
    ;;
  *)
    echo "usage: context.sh used | compact <ledger>" >&2
    exit 2
    ;;
esac
