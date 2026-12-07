# Global defaults for every node.
Exec {
  path    => ['/usr/local/sbin', '/usr/local/bin', '/usr/sbin', '/usr/bin', '/sbin', '/bin'],
  timeout => 900,
}
Package { require => Exec['apt_update'] }

node /^mgmt/ {
  include role::management
}

node /^app/ {
  include role::employee_portal
}

node default {
  notice("No role assigned to ${trusted['certname']}")
}
