# Autotunnel

Automatically SSH into a remote Slurm cluster, discover the active compute node running a job, and create a port-forward tunnel to it.

## Overview

This toolkit solves a common HPC workflow problem: connecting to a compute node inside a Slurm job via SSH tunnel. It handles the node discovery automatically so you don't have to look up node names manually.

### Components

| Script | Purpose |
|---|---|
| `tunnel.sh` | Main entry point — finds the active node and opens the tunnel |
| `get_active_node.sh` | Helper — extracts the active node name from `squeue` output |
| `kill-tunnel.sh` | Utility — tears down existing SSH tunnels to the remote host |

## Prerequisites

- **SSH access** to `setonix.pawsey.org.au` (configured keys recommended)
- **Slurm account** (`uvaretto`) with active or queued jobs on the cluster
- `ssh`, `squeue`, `pgrep`, `awk` available locally

## Usage

### Create a tunnel

```bash
./tunnel.sh <local-port>
```

Example — forward local port `8080` to the active node's port `4000`:

```bash
./tunnel.sh 8080
```

What happens:

1. Any existing tunnel to the remote host is killed first.
2. `squeue -u uvaretto` is run on the remote to list your jobs.
3. `get_active_node.sh` parses the output and returns the first node with state `R` (Running).
4. An SSH tunnel is opened: `localhost:<port> → <node>:4000`.

The tunnel runs in the background and the script returns control to your shell.

### Kill an existing tunnel

```bash
./kill-tunnel.sh
```

This finds and terminates all SSH processes matching `uvaretto@setonix.pawsey.org.au`.

### Discover the active node (standalone)

You can pipe `squeue` output directly into the helper:

```bash
ssh uvaretto@setonix.pawsey.org.au "squeue -u uvaretto" | ./get_active_node.sh
```

Output is the node name (e.g. `c001`) or an error if no active job is found.

## How it works

```
┌──────────┐    SSH tunnel     ┌─────────────┐
│  Local   │ ───────────────►  │  setonix    │
│  machine │  localhost:PORT  │  .pawsey.org │
│          │                  │      .au    │
└──────────┘                  └──────┬──────┘
                                    │
                          ┌─────────▼────────┐
                          │  Active Node    │  (state "R")
                          │  :4000          │
                          └─────────────────┘
```

1. **Node discovery** — `squeue -u <user>` lists all jobs. The first one in state `R` (Running) determines the target node.
2. **Tunnel creation** — `ssh -N -L <local_port>:<node>:4000 <user>@<host>` forwards traffic without executing a remote command (`-N`), running in the background (`&`).
3. **Tunnel cleanup** — `pgrep -f` finds existing SSH tunnel processes by hostname pattern and kills them.

## Configuration

The following values are hardcoded in the scripts and may need updating for different environments:

| Value | Location | Description |
|---|---|---|
| `uvaretto` | All scripts | Remote SSH / Slurm username |
| `setonix.pawsey.org.au` | All scripts | Remote cluster hostname |
| `4000` | `tunnel.sh` | Port on the remote compute node to forward to |

## Notes

- The tunnel runs **detached in the background**. Use `kill-tunnel.sh` to clean it up.
- If no active job is found, `get_active_node.sh` prints an error to stderr and exits with code 1, which will cause `tunnel.sh` to fail.
- The script references `kill-tunnel.sh` and `get_active_node.sh` from `/home/ugo/opt/llama.cpp-cli/` — local copies also exist in this directory.
