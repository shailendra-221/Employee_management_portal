#!/usr/bin/env bash
# Copy the Puppet environment to the master (keeps data/secrets.yaml) and validate syntax.
set -euo pipefail
[ "$EUID" -eq 0 ] || exec sudo "$0" "$@"
SRC="$(cd "$(dirname "$0")/../puppet/environments/production" && pwd)"
DST=/etc/puppetlabs/code/environments/production
mkdir -p "$DST"
rsync -a --delete --exclude 'data/secrets.yaml' "$SRC"/ "$DST"/
[ -f "$DST/data/secrets.yaml" ] || echo "WARNING: $DST/data/secrets.yaml is missing. Copy secrets.yaml.example to it and edit."
/opt/puppetlabs/bin/puppet parser validate "$DST"/manifests/site.pp "$DST"/modules/*/manifests/*.pp
echo "Puppet code deployed and syntax is valid."
