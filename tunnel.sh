#!/usr/bin/env bash
PORT=$1
/home/ugo/opt/llama.cpp-cli/kill-tunnel.sh
NID=$(ssh uvaretto@setonix.pawsey.org.au "squeue -u uvaretto" | /home/ugo/opt/llama.cpp-cli/get_active_node.sh)
ssh -N -L "$PORT:$NID:4000" uvaretto@setonix.pawsey.org.au >/dev/null &
