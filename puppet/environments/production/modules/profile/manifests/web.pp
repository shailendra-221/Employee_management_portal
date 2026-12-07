# Apache2 + mod_wsgi, HTTP and HTTPS vhosts, self-signed certificate, security headers.
class profile::web (
  Boolean $enable_https = true,
  String $server_name = 'app-server',
) {
  $app_dir  = lookup('profile::app::app_dir', String, 'first', '/opt/employee-portal')
  $app_src  = "${app_dir}/app"
  $venv     = "${app_dir}/venv"
  $ssl_cert = '/etc/ssl/certs/employee-portal.crt'
  $ssl_key  = '/etc/ssl/private/employee-portal.key'

  package { ['apache2', 'libapache2-mod-wsgi-py3']: ensure => installed }

  exec { 'a2enmod_headers':
    command => 'a2enmod headers',
    creates => '/etc/apache2/mods-enabled/headers.load',
    require => Package['apache2'],
    notify  => Service['apache2'],
  }
  exec { 'a2enmod_ssl':
    command => 'a2enmod ssl',
    creates => '/etc/apache2/mods-enabled/ssl.load',
    require => Package['apache2'],
    notify  => Service['apache2'],
  }

  exec { 'self_signed_cert':
    command => "openssl req -x509 -nodes -days 365 -newkey rsa:2048 -keyout ${ssl_key} -out ${ssl_cert} -subj \"/CN=${server_name}\"",
    creates => $ssl_cert,
    require => Package['openssl'],
    before  => Service['apache2'],
  }

  file { '/etc/apache2/sites-available/employee-portal.conf':
    content => template('profile/vhost.conf.erb'),
    require => Package['apache2'],
    notify  => Service['apache2'],
  }
  file { '/etc/apache2/sites-enabled/employee-portal.conf':
    ensure  => link,
    target  => '/etc/apache2/sites-available/employee-portal.conf',
    require => File['/etc/apache2/sites-available/employee-portal.conf'],
    notify  => Service['apache2'],
  }
  file { '/etc/apache2/sites-enabled/000-default.conf':
    ensure  => absent,
    require => Package['apache2'],
    notify  => Service['apache2'],
  }

  service { 'apache2':
    ensure  => running,
    enable  => true,
    require => Package['apache2'],
  }
}
