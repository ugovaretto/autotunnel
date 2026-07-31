#!/bin/bash
# Kill SSH tunnels matching the given host.
#
# Usage:
#   ./kill-tunnel.sh                  # uses default host
#   ./kill-tunnel.sh user@cluster.edu  # uses specified host
#
# Arguments:
#   $1 - Host to match (optional, defaults to current user @ setonix)
#
# Environment:
#   HOST - can also be set via environment variable

set -euo pipefail

HOST="${1:-${HOST:-$(whoami)@setonix.pawsey.org.au}}"
PATTERN="ssh.*${HOST}"

PIDS=$(pgrep -f "$PATTERN" 2>/dev/null || true)

if [ -n "$PIDS" ]; then
  echo "Found SSH tunnel(s) to $HOST:"
  echo "$PIDS"
  kill -- $PIDS 2>/dev/null || true
  echo "SSH tunnel(s) killed."
else
  echo "No SSH tunnel to $HOST found."
fi
