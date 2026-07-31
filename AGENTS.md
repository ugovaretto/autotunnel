# Autotunnel

## Description

Automatically SSH into a remote Slurm cluster, discover the active compute node running a job, and create a port-forward tunnel to it.

## Design Decisions

- **Node discovery is automatic** — the user can optionally specify a job name; the active node is found by querying `squeue` and filtering for jobs in state `R` (Running).
- **Configurable defaults** — all parameters (user, host, ports, job name) have sensible defaults derived from the current local user (`$(whoami)`), so the scripts work out-of-the-box without configuration.
- **Detached background tunnel** — `tunnel.sh` opens the SSH tunnel in the background and returns immediately, allowing the user to continue working in their shell.
- **Idempotent tunnel creation** — `tunnel.sh` kills any existing tunnel to the target host before creating a new one, preventing port conflicts and stale connections.
- **Self-contained** — all helper scripts live in the same directory and are resolved via `$(dirname "$0")`, so no absolute paths are needed.

## Implementation Details

### tunnel.sh

Main entry point. Accepts up to 5 optional arguments with defaults:

```
./tunnel.sh [LOCAL_PORT] [JOB_NAME] [REMOTE_USER] [REMOTE_PORT] [REMOTE_HOST]
```

1. Resolves the script directory via `$(dirname "$0")` for relative helper paths.
2. Calls `kill-tunnel.sh` with the target host to remove any existing tunnel.
3. Runs `squeue -u <user> --name <job>` on the remote host via SSH.
4. Pipes the output into `get_active_node.sh` to extract the first active node name.
5. Opens an SSH tunnel: `ssh -N -L <local_port>:<node>:<remote_port> <user>@<host> &`.
6. Prints confirmation with the tunnel PID.

### get_active_node.sh

Helper script that reads `squeue` output from stdin and prints the node name of the first running job.

- Accepts an optional `$1` job name filter.
- Skips the header line (`NR == 1 { next }`).
- Matches column 6 (`$6`) against `"R"` (Running state).
- If a job name filter is provided, checks that the JOBID (column 1) starts with the filter.
- Prints column 5 (`$5`), which is the `EXEC_HOST` (node ID).
- Exits with code 1 and prints an error to stderr if no active job is found.

### kill-tunnel.sh

Finds and terminates all SSH processes matching the given host using `pgrep -f`.

- Accepts an optional `$1` host argument (defaults to `$(whoami)@setonix.pawsey.org.au`).
- Can also receive the host via the `HOST` environment variable.
- Uses `|| true` to avoid non-zero exit when no processes are found.

## Changelog

### v0.2.0 (2025-07-31)

- **Breaking change**: `tunnel.sh` signature changed from `./tunnel.sh <port>` to `./tunnel.sh [LOCAL_PORT] [JOB_NAME] [REMOTE_USER] [REMOTE_PORT] [REMOTE_HOST]` — all parameters are now optional with defaults.
- Added job name filtering via `squeue --name` and `get_active_node.sh` job name filter.
- `kill-tunnel.sh` now accepts a configurable host argument instead of hardcoded `uvaretto@setonix.pawsey.org.au`.
- All scripts default to `$(whoami)` for user/host fields, adapting to the current local user.
- Added `set -euo pipefail` to all scripts for robust error handling.
- Resolved helper script paths via `$(dirname "$0")` instead of absolute paths.

### v0.1.0 (2025-07-31)

- Initial release.
- `tunnel.sh` — create SSH tunnel to active Slurm compute node.
- `get_active_node.sh` — extract active node from `squeue` output.
- `kill-tunnel.sh` — tear down existing SSH tunnels.
