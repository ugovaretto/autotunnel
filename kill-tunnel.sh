#!/bin/bash
# Kill SSH tunnel to setonix.pawsey.org.au if it exists

HOST="uvaretto@setonix.pawsey.org.au"
PATTERN="ssh.*${HOST}"

PIDS=$(pgrep -f "$PATTERN" 2>/dev/null)

if [ -n "$PIDS" ]; then
  echo "Found SSH tunnel(s) to $HOST:"
  echo "$PIDS"
  kill -- $PIDS 2>/dev/null
  echo "SSH tunnel(s) killed."
else
  echo "No SSH tunnel to $HOST found."
fi
