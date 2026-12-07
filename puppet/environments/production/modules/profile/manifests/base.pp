# Updates, tools, automatic security updates, SSH hardening, UFW firewall.
class profile::base (
  Array[String] $firewall_rules = ['allow 22/tcp'],
  Boolean $disable_ssh_password = true,
) {
  exec { 'apt_update':
    command  => 'apt-get update',
    provider => shell,
    unless   => 'test $(( $(date +%s) - $(stat -c %Y /var/cache/apt/pkgcache.bin 2>/dev/null || echo 0) )) -lt 86400',
  }

  package { ['git', 'curl', 'openssl', 'ufw', 'unattended-upgrades', 'rsync']:
    ensure => installed,
  }

  file { '/etc/apt/apt.conf.d/20auto-upgrades':
    content => "APT::Periodic::Update-Package-Lists \"1\";\nAPT::Periodic::Unattended-Upgrade \"1\";\n",
    require => Package['unattended-upgrades'],
  }

  # SSH hardening (drop-in file; Ubuntu 22.04 includes sshd_config.d)
  if $disable_ssh_password {
    file { '/etc/ssh/sshd_config.d/99-hardening.conf':
      content => "PasswordAuthentication no\nPermitRootLogin no\nKbdInteractiveAuthentication no\n",
      notify  => Service['ssh'],
    }
  }
  service { 'ssh': ensure => running, enable => true }

  # Firewall: SSH rule is in the list and is applied BEFORE ufw is enabled.
  file { '/etc/ufw/puppet-rules.txt':
    content => "${join($firewall_rules, "\n")}\n",
    require => Package['ufw'],
  }
  file { '/usr/local/sbin/apply-ufw.sh':
    source => 'puppet:///modules/profile/apply-ufw.sh',
    mode   => '0755',
  }
  exec { 'ufw_apply':
    command     => '/usr/local/sbin/apply-ufw.sh',
    refreshonly => true,
    subscribe   => [File['/etc/ufw/puppet-rules.txt'], File['/usr/local/sbin/apply-ufw.sh']],
  }
  exec { 'ufw_enable':
    command  => 'ufw --force enable',
    unless   => 'ufw status | grep -q "Status: active"',
    provider => shell,
    require  => Exec['ufw_apply'],
  }
}
