# Autotunnel

## Description

Automatically SSH into a remote Slurm cluster, discover the active compute node running a job, and create a port-forward tunnel to it.

## Design Decisions

- **Node discovery is automatic** — the user only needs to specify a local port; the active node is found by querying `squeue` and filtering for jobs in state `R` (Running).
- **Hardcoded credentials** — the username (`uvaretto`) and hostname (`setonix.pawsey.org.au`) are embedded in the scripts. This is intentional for a personal workflow; externalizing them to a config file was deferred.
- **Detached background tunnel** — `tunnel.sh` opens the SSH tunnel in the background and returns immediately, allowing the user to continue working in their shell.
- **Idempotent tunnel creation** — `tunnel.sh` kills any existing tunnel to the remote host before creating a new one, preventing port conflicts and stale connections.

## Implementation Details

### tunnel.sh

Main entry point. Accepts a single argument: the local port to forward.

1. Calls `kill-tunnel.sh` to remove any existing tunnel.
2. Runs `squeue -u uvaretto` on the remote host via SSH.
3. Pipes the output into `get_active_node.sh` to extract the first active node name.
4. Opens an SSH tunnel: `ssh -N -L <local_port>:<node>:4000 uvaretto@setonix.pawsey.org.au &`.

### get_active_node.sh

Helper script that reads `squeue` output from stdin and prints the node name of the first running job.

- Skips the header line (`NR == 1 { next }`).
- Matches column 6 (`$6`) against `"R"` (Running state).
- Prints column 5 (`$5`), which is the `EXEC_HOST` (node ID).
- Exits with code 1 and prints an error to stderr if no active job is found.

### kill-tunnel.sh

Finds and terminates all SSH processes matching `uvaretto@setonix.pawsey.org.au` using `pgrep -f`.

## Changelog

### v0.1.0 (2025-07-31)

- Initial release.
- `tunnel.sh` — create SSH tunnel to active Slurm compute node.
- `get_active_node.sh` — extract active node from `squeue` output.
- `kill-tunnel.sh` — tear down existing SSH tunnels.
