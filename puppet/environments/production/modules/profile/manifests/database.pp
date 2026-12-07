# MySQL on localhost, application database, least-privilege user, nightly backup.
class profile::database (
  String $db_password,
  String $db_name = 'employee_db',
  String $db_user = 'employee_user',
  String $backup_dir = '/var/backups/mysql',
) {
  package { 'mysql-server': ensure => installed }

  file { '/etc/mysql/mysql.conf.d/zz-portal.cnf':
    content => "[mysqld]\nbind-address = 127.0.0.1\n",
    require => Package['mysql-server'],
    notify  => Service['mysql'],
  }
  service { 'mysql':
    ensure  => running,
    enable  => true,
    require => Package['mysql-server'],
  }

  exec { 'create_database_user':
    command   => "mysql -e \"CREATE DATABASE IF NOT EXISTS ${db_name} CHARACTER SET utf8mb4; CREATE USER IF NOT EXISTS '${db_user}'@'localhost' IDENTIFIED BY '${db_password}'; ALTER USER '${db_user}'@'localhost' IDENTIFIED BY '${db_password}'; GRANT ALL PRIVILEGES ON ${db_name}.* TO '${db_user}'@'localhost'; FLUSH PRIVILEGES;\"",
    unless    => "mysql -u${db_user} -p'${db_password}' -e 'USE ${db_name}'",
    logoutput => false,
    require   => Service['mysql'],
  }

  file { $backup_dir: ensure => directory, mode => '0700' }
  file { '/usr/local/sbin/backup_mysql.sh':
    content => template('profile/backup_mysql.sh.erb'),
    mode    => '0750',
  }
  cron { 'mysql_backup':
    command => '/usr/local/sbin/backup_mysql.sh',
    user    => 'root',
    hour    => 2,
    minute  => 30,
    require => [File['/usr/local/sbin/backup_mysql.sh'], File[$backup_dir]],
  }
}
