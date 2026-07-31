#!/usr/bin/env bash
# Extracts the EXEC_HOST (node id) of the first active job from `squeue -u uvaretto` output.
# Usage: squeue -u uvaretto | ./get_active_node.sh

awk '
NR == 1 { next }
$6 == "R" { print $5; found = 1; exit }
END { if (found != 1) { print "No active job found" > "/dev/stderr"; exit 1 } }
' <&0
