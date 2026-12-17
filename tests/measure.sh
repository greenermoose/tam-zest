#!/bin/sh
# Optional Linux trial instrument. Sample one command and its descendants.
set -eu
if [ "$#" -eq 0 ]; then
    echo 'Usage: sh tests/measure.sh command [arguments...]' >&2
    exit 2
fi
for tool in ps awk; do
    command -v "$tool" >/dev/null || { echo "Missing $tool for sampling" >&2; exit 2; }
done

sample() {
    peak=0 count=0
    while kill -0 "$1" 2>/dev/null; do
        total=$(ps -e -o pid=,ppid=,rss= | awk -v root="$1" '
            { parent[$1]=$2; rss[$1]=$3 }
            END {
                for (pid in parent) {
                    p=pid
                    while (p && p != root) p=parent[p]
                    if (p == root) total+=rss[pid]
                }
                print total+0
            }')
        if [ "$total" -gt 0 ]; then
            count=$((count + 1))
            if [ "$total" -gt "$peak" ]; then peak=$total; fi
        fi
        sleep 0.2
    done
    if [ "$count" -eq 0 ]; then
        echo 'No memory samples captured' >&2
    else
        echo "Sampled tree RSS peak: $peak KiB ($count samples)" >&2
    fi
}

read -r start rest < /proc/uptime
"$@" <&0 &
child=$!
trap 'kill -TERM "$child" 2>/dev/null || true' INT TERM HUP
sample "$child" &
monitor=$!
result=0
wait "$child" || result=$?
read -r end rest < /proc/uptime
wait "$monitor" || echo 'Memory sampler interrupted' >&2
awk -v start="$start" -v end="$end" 'BEGIN {printf "Elapsed: %.2f s\n", end-start}' >&2
exit "$result"
