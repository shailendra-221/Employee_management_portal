#!/usr/bin/env bash
# Rebuild UFW rules from /etc/ufw/puppet-rules.txt (managed by Puppet).
set -e
ufw --force reset >/dev/null
ufw default deny incoming
ufw default allow outgoing
while IFS= read -r rule; do
  [ -n "$rule" ] && ufw $rule
done < /etc/ufw/puppet-rules.txt
ufw --force enable
