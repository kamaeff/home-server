#!/bin/sh

. /common-functions.sh

failed_runs=0
# hook run-job to print additional info
run-job() {
    local status
    local ecmd=einfo
    einfo "running on-start job 'run-job $*'"
    command run-job "$@"; status="$?"
    [ "$status" -ne 0 ] && {
        : $((failed_runs++))
        ecmd=eerror
    }
    $ecmd "on-start job 'run-job $*' finished with exit code $status"
}

### JOBS_START

run-job --ping="$HC_I_AM_ALIVE" --nostartping true

### JOBS_END

if [ "$failed_runs" -ne 0 ]; then
    einfo "number of failed on-start jobs: $failed_runs"
else
    einfo 'all on-start jobs succeded'
fi
[ "$failed_runs" -gt 255 ] && failed_runs=255
exit $failed_runs
