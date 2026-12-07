#!/usr/bin/env bash
# Usage: check_puppet_age.sh -w <warn seconds> -c <crit seconds>   (run through sudo)
W=3600; C=7200
while getopts "w:c:" o; do case $o in w) W=$OPTARG;; c) C=$OPTARG;; esac; done
F=/opt/puppetlabs/puppet/cache/state/last_run_summary.yaml
if [ ! -r "$F" ]; then echo "CRITICAL - $F not found, agent never ran"; exit 2; fi
last=$(awk '/last_run:/ {print $2; exit}' "$F")
if [ -z "$last" ]; then echo "UNKNOWN - last_run not found"; exit 3; fi
age=$(( $(date +%s) - last ))
msg="last Puppet run ${age}s ago | age=${age}s;${W};${C}"
if   [ "$age" -gt "$C" ]; then echo "CRITICAL - $msg"; exit 2
elif [ "$age" -gt "$W" ]; then echo "WARNING - $msg"; exit 1
else echo "OK - $msg"; exit 0; fi
