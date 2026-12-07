class role::employee_portal {
  $nagios_ip = lookup('network::nagios_ip')
  $admin_ip  = lookup('network::admin_ip', String, 'first', 'any')
  $ssh_rule  = $admin_ip ? {
    'any'   => 'allow 22/tcp',
    default => "allow from ${admin_ip} to any port 22 proto tcp",
  }

  class { 'profile::base':
    firewall_rules => [
      $ssh_rule, 'allow 80/tcp', 'allow 443/tcp',
      "allow from ${nagios_ip} to any port 5666 proto tcp",
    ],
  }
  include profile::database
  include profile::app
  include profile::web
  include profile::monitoring_agent

  Class['profile::base'] -> Class['profile::database'] -> Class['profile::app'] ~> Class['profile::web']
  Class['profile::base'] -> Class['profile::monitoring_agent']
}
