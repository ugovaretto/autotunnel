#!/usr/bin/env bash
# Automatically create an SSH tunnel to the active compute node running a Slurm job.
#
# Usage:
#   ./tunnel.sh [LOCAL_PORT] [JOB_NAME] [REMOTE_USER] [REMOTE_PORT] [REMOTE_HOST]
#
# Arguments (all optional, shown with defaults):
#   LOCAL_PORT    - Local port to forward to              (default: 4000)
#   JOB_NAME      - Slurm job name to filter by           (default: litellm)
#   REMOTE_USER   - Username on the remote cluster       (default: current local user)
#   REMOTE_PORT   - Port on the remote compute node      (default: 4000)
#   REMOTE_HOST   - SSH address of the cluster           (default: <current user>@setonix.pawsey.org.au)
#
# Examples:
#   ./tunnel.sh                                    # all defaults
#   ./tunnel.sh 8080                               # local port 8080, everything else default
#   ./tunnel.sh 8080 myjob myuser 5000 myuser@cluster.edu  # everything custom

set -euo pipefail

# --- Defaults ---
LOCAL_PORT="${1:-4000}"
JOB_NAME="${2:-litellm}"
REMOTE_USER="${3:-$(whoami)}"
REMOTE_PORT="${4:-4000}"
REMOTE_HOST="${5:-$(whoami)@setonix.pawsey.org.au}"

# Resolve script directory for relative paths to helpers
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# 1. Kill any existing tunnel to this host
HOST="$REMOTE_HOST" bash "$SCRIPT_DIR/kill-tunnel.sh"

# 2. Find the active node for the specified job
#    squeue --name filters by job name; get_active_node.sh extracts the node from the output
NID=$(ssh "$REMOTE_HOST" "squeue -u $REMOTE_USER --name $JOB_NAME" | bash "$SCRIPT_DIR/get_active_node.sh")

# 3. Open the tunnel: localhost:<LOCAL_PORT> -> <node>:<REMOTE_PORT>
ssh -N -L "${LOCAL_PORT}:${NID}:${REMOTE_PORT}" "$REMOTE_HOST" >/dev/null 2>&1 &

echo "Tunnel established: localhost:${LOCAL_PORT} -> ${NID}:${REMOTE_PORT}"
echo "PID: $!"
