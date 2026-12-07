#!/usr/bin/env bash
# Run on app-server.  Usage: sudo MGMT_IP=10.0.1.10 ./setup_puppet_agent.sh
set -euo pipefail
[ "$EUID" -eq 0 ] || exec sudo "$0" "$@"
: "${MGMT_IP:?Set MGMT_IP to the private IP of mgmt-server}"

hostnamectl set-hostname app-server
grep -q " puppet$" /etc/hosts || echo "$MGMT_IP mgmt-server puppet" >> /etc/hosts
grep -q " app-server" /etc/hosts || echo "127.0.1.1 app-server" >> /etc/hosts

wget -q https://apt.puppet.com/puppet8-release-jammy.deb -O /tmp/puppet8.deb
dpkg -i /tmp/puppet8.deb
apt-get update -y
apt-get install -y puppet-agent

export PATH=$PATH:/opt/puppetlabs/bin
puppet config set server puppet --section main
puppet config set runinterval 300 --section agent
systemctl enable puppet
puppet ssl bootstrap || true
echo
echo "Certificate request sent. On mgmt-server run:  sudo /opt/puppetlabs/bin/puppetserver ca sign --certname app-server"
echo "Then on this server run:                       sudo /opt/puppetlabs/bin/puppet agent -t"
