class role::management {
  $app_ip   = lookup('network::app_ip')
  $admin_ip = lookup('network::admin_ip', String, 'first', 'any')
  $ssh_rule = $admin_ip ? {
    'any'   => 'allow 22/tcp',
    default => "allow from ${admin_ip} to any port 22 proto tcp",
  }
  $web_rule = $admin_ip ? {
    'any'   => 'allow 80/tcp',
    default => "allow from ${admin_ip} to any port 80 proto tcp",
  }

  class { 'profile::base':
    firewall_rules => [
      $ssh_rule, $web_rule,
      "allow from ${app_ip} to any port 8140 proto tcp",
    ],
  }
  include profile::nagios_server
  Class['profile::base'] -> Class['profile::nagios_server']
}
