# Autotunnel

Automatically SSH into a remote Slurm cluster, discover the active compute node running a job, and create a port-forward tunnel to it.

## Overview

This toolkit solves a common HPC workflow problem: connecting to a compute node inside a Slurm job via SSH tunnel. It handles the node discovery automatically so you don't have to look up node names manually.

### Components

| Script | Purpose |
|---|---|
| [`tunnel.sh`](#tunnelsh) | Main entry point — finds the active node and opens the tunnel |
| [`get_active_node.sh`](#get_active_nodesh) | Helper — extracts the active node name from `squeue` output |
| [`kill-tunnel.sh`](#kill-tunnelsh) | Utility — tears down existing SSH tunnels to the remote host |

## Prerequisites

- **SSH access** to the remote cluster (configured keys recommended)
- **Slurm account** with active or queued jobs on the cluster
- `ssh`, `squeue`, `pgrep`, `awk` available locally

## Usage

### Create a tunnel

```bash
./tunnel.sh [LOCAL_PORT] [JOB_NAME] [REMOTE_USER] [REMOTE_PORT] [REMOTE_HOST]
```

All arguments are optional. Below are the defaults:

| Arg | Default |
|---|---|
| `LOCAL_PORT` | `4000` |
| `JOB_NAME` | `litellm` |
| `REMOTE_USER` | current local user (`$(whoami)`) |
| `REMOTE_PORT` | `4000` |
| `REMOTE_HOST` | `<current user>@setonix.pawsey.org.au` |

#### Examples

```bash
# All defaults — forward localhost:4000 to the active "litellm" job's node:4000
./tunnel.sh

# Custom local port, everything else default
./tunnel.sh 8080

# Everything custom
./tunnel.sh 8080 myjob myuser 5000 myuser@cluster.edu
```

What happens:

1. Any existing tunnel to the target host is killed first.
2. `squeue -u <user> --name <job>` is run on the remote to list your jobs, filtered by job name.
3. `get_active_node.sh` parses the output and returns the first node with state `R` (Running).
4. An SSH tunnel is opened: `localhost:<LOCAL_PORT> → <node>:<REMOTE_PORT>`.

The tunnel runs in the background and the script returns control to your shell.

### Kill an existing tunnel

```bash
./kill-tunnel.sh [HOST]
```

Finds and terminates all SSH processes matching the given `HOST` (defaults to `$(whoami)@setonix.pawsey.org.au`).

#### Examples

```bash
# Kill tunnels to default host
./kill-tunnel.sh

# Kill tunnels to a specific host
./kill-tunnel.sh otheruser@other-cluster.edu
```

### Discover the active node (standalone)

You can pipe `squeue` output directly into the helper:

```bash
ssh uvaretto@setonix.pawsey.org.au "squeue -u uvaretto" | ./get_active_node.sh
```

With a job name filter:

```bash
ssh uvaretto@setonix.pawsey.org.au "squeue -u uvaretto" | ./get_active_node.sh litellm
```

Output is the node name (e.g. `c001`) or an error if no active job is found.

## How it works

```
┌──────────┐    SSH tunnel    ┌─────────────┐
│  Local   │ ───────────────► │  Remote     │
│  machine │  localhost:PORT  │  Cluster    │
│          │                  │             │
└──────────┘                  └──────┬──────┘
                                     │
                           ┌─────────▼────────┐
                           │  Active Node     │  (state "R")
                           │  :REMOTE_PORT    │
                           └─────────────────-┘
```

1. **Tunnel cleanup** — `kill-tunnel.sh` finds existing SSH tunnel processes by hostname pattern and kills them.
2. **Node discovery** — `squeue -u <user> --name <job>` lists your jobs, filtered by job name. The first one in state `R` (Running) determines the target node.
3. **Tunnel creation** — `ssh -N -L <local_port>:<node>:<remote_port> <user>@<host>` forwards traffic without executing a remote command (`-N`), running in the background (`&`).

## Notes

- The tunnel runs **detached in the background**. Use `kill-tunnel.sh` to clean it up.
- If no active job is found, `get_active_node.sh` prints an error to stderr and exits with code 1, which will cause `tunnel.sh` to fail.
- All scripts use `$(whoami)` as the default for user/host fields, so they adapt to the current local user automatically.

## Agent configuration

Once you have established a tunnel you can point your client at `http://localhost:<local port>` with
a dummy key e.g. "nokey".

To retrieve the model names run `curl http://localhost:<local port>/v1/models` or use an LLM client
like Jan or OpenWebUI to list the models.

Both OpenAI and Anthropic formats are supported.

## Claude Code configuration

Source the following parameters to configure Claude code before launching it.

Create a file `claude-setonix.env` with the following parameters set:

```
# Point Claude Code to your local LiteLLM proxy port
export ANTHROPIC_BASE_URL="http://localhost:4000"

# Inject your local dummy API key configured in the config file
export ANTHROPIC_AUTH_TOKEN="sk-local-key"

# Tell Claude which model alias to request from LiteLLM
# e.g.
export ANTHROPIC_MODEL="setonix/kat-dev-pro-v2.5-q8"
```

Then

```
> source ./claude-setonix.env
> claude
```
