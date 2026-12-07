# Django application: code from GitHub, venv, dependencies, migrations, static files, admin user.
class profile::app (
  String $app_repo,
  String $allowed_hosts,
  String $django_secret_key,
  String $admin_password,
  String $app_branch = 'main',
  String $app_dir = '/opt/employee-portal',
  String $admin_user = 'admin',
  String $admin_email = 'admin@example.com',
  Boolean $load_demo_data = false,
) {
  $db_name     = lookup('profile::database::db_name', String, 'first', 'employee_db')
  $db_user     = lookup('profile::database::db_user', String, 'first', 'employee_user')
  $db_password = lookup('profile::database::db_password')

  $app_src = "${app_dir}/app"
  $venv    = "${app_dir}/venv"
  $python  = "${venv}/bin/python"

  package { ['python3', 'python3-venv', 'python3-pip']: ensure => installed }

  file { '/etc/employee-portal.env':
    content   => template('profile/env.erb'),
    owner     => 'root',
    group     => 'www-data',
    mode      => '0640',
    show_diff => false,
  }

  exec { 'app_git_clone':
    command => "git clone --branch ${app_branch} ${app_repo} ${app_dir}",
    creates => "${app_dir}/.git",
    require => Package['git'],
  }

  exec { 'app_git_pull':
    command  => "git -C ${app_dir} pull --ff-only",
    provider => shell,
    onlyif   => "git -C ${app_dir} fetch --quiet && [ \"\$(git -C ${app_dir} rev-parse HEAD)\" != \"\$(git -C ${app_dir} rev-parse @{u})\" ]",
    require  => Exec['app_git_clone'],
  }

  exec { 'app_venv':
    command => "python3 -m venv ${venv}",
    creates => "${venv}/bin/python",
    require => [Exec['app_git_clone'], Package['python3-venv']],
  }

  exec { 'app_pip_install':
    command  => "${venv}/bin/pip install -r ${app_src}/requirements.txt && touch ${venv}/.req-stamp",
    provider => shell,
    unless   => "test ${venv}/.req-stamp -nt ${app_src}/requirements.txt",
    require  => [Exec['app_venv'], Exec['app_git_pull']],
  }

  exec { 'app_migrate':
    command => "${python} manage.py migrate --noinput",
    cwd     => $app_src,
    unless  => "${python} manage.py migrate --check",
    require => [Exec['app_pip_install'], File['/etc/employee-portal.env'], Exec['create_database_user']],
  }

  exec { 'app_collectstatic':
    command => "${python} manage.py collectstatic --noinput",
    cwd     => $app_src,
    creates => "${app_src}/staticfiles/admin",
    require => Exec['app_migrate'],
  }
  exec { 'app_collectstatic_refresh':
    command     => "${python} manage.py collectstatic --noinput",
    cwd         => $app_src,
    refreshonly => true,
    subscribe   => Exec['app_git_pull'],
    require     => Exec['app_collectstatic'],
  }

  exec { 'app_admin_user':
    command => "${python} manage.py ensure_admin",
    cwd     => $app_src,
    unless  => "${python} manage.py ensure_admin --check",
    require => Exec['app_migrate'],
  }

  if $load_demo_data {
    exec { 'app_seed_demo':
      command     => "${python} manage.py seed_demo",
      cwd         => $app_src,
      refreshonly => true,
      subscribe   => Exec['app_migrate'],
    }
  }
}
