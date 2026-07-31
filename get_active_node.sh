#!/usr/bin/env bash
# Extracts the EXEC_HOST (node id) of the first active job from squeue output.
#
# Usage:
#   squeue -u uvaretto | ./get_active_node.sh
#   squeue -u uvaretto | ./get_active_node.sh litellm
#
# Arguments:
#   $1 - Job name filter (optional). If provided, only jobs whose JOBID
#        starts with this name are considered.

set -euo pipefail

JOB_NAME_FILTER="${1:-}"

awk -v job_filter="$JOB_NAME_FILTER" '
NR == 1 { next }
$6 == "R" {
    # If a job name filter is provided, check if the JOBID (col 1) starts with it
    if (job_filter == "" || index($1, job_filter) == 1) {
        print $5
        found = 1
        exit
    }
}
END {
    if (found != 1) {
        if (job_filter != "") {
            printf "No active job found matching name \"%s\"\n", job_filter > "/dev/stderr"
        } else {
            print "No active job found" > "/dev/stderr"
        }
        exit 1
    }
}
' <&0
