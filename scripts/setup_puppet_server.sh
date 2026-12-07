#!/usr/bin/env bash
# Run on mgmt-server (Ubuntu 22.04, >= 2 GB RAM).  Usage: sudo ./setup_puppet_server.sh
set -euo pipefail
[ "$EUID" -eq 0 ] || exec sudo "$0" "$@"
HERE="$(cd "$(dirname "$0")" && pwd)"
IP="${MGMT_IP:-$(hostname -I | awk '{print $1}')}"

hostnamectl set-hostname mgmt-server
grep -q " puppet$" /etc/hosts || echo "$IP mgmt-server puppet" >> /etc/hosts

wget -q https://apt.puppet.com/puppet8-release-jammy.deb -O /tmp/puppet8.deb
dpkg -i /tmp/puppet8.deb
apt-get update -y
apt-get install -y puppetserver rsync

# Limit Java heap to 512 MB
sed -i 's/^JAVA_ARGS=.*/JAVA_ARGS="-Xms512m -Xmx512m -Djruby.logger.class=com.puppetlabs.jruby_utils.jruby.Slf4jLogger"/' /etc/default/puppetserver
systemctl enable --now puppetserver

export PATH=$PATH:/opt/puppetlabs/bin
puppet config set server puppet --section main
puppet config set runinterval 300 --section agent
"$HERE/deploy_puppet_code.sh"
echo
echo "Next: create /etc/puppetlabs/code/environments/production/data/secrets.yaml, then run:"
echo "  sudo /opt/puppetlabs/bin/puppet agent -t     (twice if Nagios needs a second pass)"
