#!/usr/bin/env bash
# Usage: check_mem.sh -w <warn % free> -c <crit % free>
W=20; C=10
while getopts "w:c:" o; do case $o in w) W=$OPTARG;; c) C=$OPTARG;; esac; done
total=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
avail=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)
if [ -z "$total" ] || [ -z "$avail" ]; then echo "UNKNOWN - cannot read /proc/meminfo"; exit 3; fi
pct=$(( avail * 100 / total ))
msg="${pct}% memory available | mem_avail_pct=${pct}%;${W};${C};0;100"
if   [ "$pct" -lt "$C" ]; then echo "CRITICAL - $msg"; exit 2
elif [ "$pct" -lt "$W" ]; then echo "WARNING - $msg"; exit 1
else echo "OK - $msg"; exit 0; fi
