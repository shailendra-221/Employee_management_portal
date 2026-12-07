# NRPE daemon and custom plugins on the monitored (application) server.
class profile::monitoring_agent {
  $nagios_ip = lookup('network::nagios_ip')

  package { ['nagios-nrpe-server', 'monitoring-plugins-basic', 'monitoring-plugins-standard', 'sudo']:
    ensure => installed,
  }

  file { '/usr/local/lib/nagios': ensure => directory }
  file { '/usr/local/lib/nagios/check_mem.sh':
    source  => 'puppet:///modules/profile/check_mem.sh',
    mode    => '0755',
    require => File['/usr/local/lib/nagios'],
  }
  file { '/usr/local/lib/nagios/check_puppet_age.sh':
    source  => 'puppet:///modules/profile/check_puppet_age.sh',
    mode    => '0755',
    require => File['/usr/local/lib/nagios'],
  }

  file { '/etc/sudoers.d/nagios-puppet':
    content      => "nagios ALL=(root) NOPASSWD: /usr/local/lib/nagios/check_puppet_age.sh\n",
    mode         => '0440',
    validate_cmd => '/usr/sbin/visudo -cf %',
    require      => Package['sudo'],
  }

  file { '/etc/nagios/nrpe.cfg':
    content => template('profile/nrpe.cfg.erb'),
    require => Package['nagios-nrpe-server'],
    notify  => Service['nagios-nrpe-server'],
  }
  file { '/etc/nagios/nrpe_commands.cfg':
    source  => 'puppet:///modules/profile/nrpe_commands.cfg',
    require => Package['nagios-nrpe-server'],
    notify  => Service['nagios-nrpe-server'],
  }

  service { 'nagios-nrpe-server':
    ensure  => running,
    enable  => true,
    require => Package['nagios-nrpe-server'],
  }
}
