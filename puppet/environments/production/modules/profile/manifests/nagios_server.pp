# Nagios Core 4, web login, generated host/service definitions, contacts, mail relay.
class profile::nagios_server (
  String $web_password,
  Array[Hash] $monitored_hosts,
  String $admin_email = 'root@localhost',
  String $web_user = 'nagiosadmin',
  String $smtp_host = '',
  Integer $smtp_port = 587,
  String $smtp_user = '',
  String $smtp_password = '',
) {
  package { ['nagios4', 'monitoring-plugins', 'nagios-nrpe-plugin', 'apache2', 'apache2-utils', 'msmtp-mta', 'bsd-mailx']:
    ensure => installed,
  }

  file { '/usr/local/sbin/make_htdigest.sh':
    source => 'puppet:///modules/profile/make_htdigest.sh',
    mode   => '0750',
  }
  exec { 'nagios_web_user':
    command => "/usr/local/sbin/make_htdigest.sh ${web_user} ${web_password}",
    creates => '/etc/nagios4/htdigest.users',
    require => [Package['nagios4'], File['/usr/local/sbin/make_htdigest.sh']],
    notify  => Service['apache2'],
  }
  exec { 'a2enmod_nagios_web':
    command  => 'a2enmod cgi rewrite auth_digest authz_groupfile',
    unless   => 'test -e /etc/apache2/mods-enabled/auth_digest.load && test -e /etc/apache2/mods-enabled/cgi.load',
    provider => shell,
    require  => Package['apache2'],
    notify   => Service['apache2'],
  }

  file { '/etc/nagios4/conf.d/employee-portal.cfg':
    content => template('profile/nagios_objects.cfg.erb'),
    require => Package['nagios4'],
    notify  => Service['nagios4'],
  }

  if $smtp_host != '' {
    file { '/etc/msmtprc':
      content   => template('profile/msmtprc.erb'),
      mode      => '0644',
      show_diff => false,
      require   => Package['msmtp-mta'],
    }
  }

  service { 'nagios4':
    ensure  => running,
    enable  => true,
    require => [Package['nagios4'], Package['nagios-nrpe-plugin']],
  }
  service { 'apache2':
    ensure  => running,
    enable  => true,
    require => Package['apache2'],
  }
}
