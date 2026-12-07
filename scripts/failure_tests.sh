#!/usr/bin/env bash
# Run on app-server. Triggers the demo failures (tests T3-T7).
# Usage: sudo ./failure_tests.sh apache|mysql|disk|cpu|drift|fix
set -uo pipefail
[ "$EUID" -eq 0 ] || exec sudo "$0" "$@"
VHOST=/etc/apache2/sites-available/employee-portal.conf
case "${1:-}" in
  apache) systemctl stop apache2; echo "Apache stopped. Watch Nagios (HTTP/HTTPS health -> CRITICAL in ~4-6 min).";;
  mysql)  systemctl stop mysql;   echo "MySQL stopped. Process check CRITICAL, /health/ returns 503.";;
  disk)
    used=$(df --output=pcent / | tail -1 | tr -dc 0-9); size=$(df --output=size -B1M / | tail -1 | tr -dc 0-9)
    need=$(( (92 - used) * size / 100 ))
    [ "$need" -gt 0 ] && fallocate -l "${need}M" /var/tmp/fill.img && echo "Filled ${need} MB (disk ~92%)." || echo "Disk already >= 92%.";;
  cpu)    echo "Burning CPU for 4 minutes..."; n=$(nproc)
          for _ in $(seq "$n"); do timeout 240 sh -c 'while :; do :; done' & done; wait;;
  drift)  echo "# manual drift $(date)" >> "$VHOST"; systemctl stop apache2; echo "Drift created. Run: sudo puppet agent -t";;
  fix)    rm -f /var/tmp/fill.img; systemctl start mysql 2>/dev/null
          /opt/puppetlabs/bin/puppet agent -t; echo "Puppet run finished (services and config restored).";;
  *) echo "Usage: $0 apache|mysql|disk|cpu|drift|fix"; exit 1;;
esac
