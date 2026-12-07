#!/usr/bin/env bash
# Usage: make_htdigest.sh <user> <password>  -> /etc/nagios4/htdigest.users
set -e
user="$1"; pass="$2"; realm="Nagios4"
hash=$(printf '%s' "${user}:${realm}:${pass}" | md5sum | cut -d' ' -f1)
echo "${user}:${realm}:${hash}" > /etc/nagios4/htdigest.users
chown root:www-data /etc/nagios4/htdigest.users
chmod 640 /etc/nagios4/htdigest.users
