# Sample Application Module
# Installs Node.js and deploys a sample metrics/logging application

class sample_app (
  String $app_dir         = '/home/ec2-user/sample-app',
  String $app_user        = 'ec2-user',
  String $app_group       = 'ec2-user',
  Integer $app_port       = 3005,
  String $log_dir         = '/opt/splunk/var/log',
  String $splunk_user     = 'splunk',
  String $splunk_group    = 'splunk',
) {

  # Ensure system is updated
  exec { 'dnf_update':
    command     => '/usr/bin/dnf update -y',
    timeout     => 600,
    refreshonly => true,
  }

  # Install Node.js
  package { 'nodejs':
    ensure   => installed,
    provider => 'dnf',
  }

  # Create splunk group
  group { $splunk_group:
    ensure => present,
  }

  # Create splunk user
  user { $splunk_user:
    ensure     => present,
    gid        => $splunk_group,
    shell      => '/bin/bash',
    managehome => false,
    require    => Group[$splunk_group],
  }

  # Add app user to splunk group
  exec { 'add_user_to_splunk_group':
    command => "/usr/sbin/usermod -a -G ${splunk_group} ${app_user}",
    unless  => "/usr/bin/groups ${app_user} | /usr/bin/grep -q ${splunk_group}",
    require => [User[$splunk_user], Group[$splunk_group]],
  }

  # Create logging directory structure
  file { ['/opt/splunk', '/opt/splunk/var', $log_dir]:
    ensure  => directory,
    owner   => $app_user,
    group   => $splunk_group,
    mode    => '2775',
    require => [User[$splunk_user], Group[$splunk_group]],
  }

  # Create application directory
  file { $app_dir:
    ensure => directory,
    owner  => $app_user,
    group  => $app_group,
    mode   => '0755',
  }

  # Deploy sample-app.js
  file { "${app_dir}/sample-app.js":
    ensure  => file,
    owner   => $app_user,
    group   => $app_group,
    mode    => '0644',
    source  => 'puppet:///modules/sample_app/sample-app.js',
    require => File[$app_dir],
  }

  # Deploy package.json
  file { "${app_dir}/package.json":
    ensure  => file,
    owner   => $app_user,
    group   => $app_group,
    mode    => '0644',
    source  => 'puppet:///modules/sample_app/package.json',
    require => File[$app_dir],
  }

  # Run npm install
  exec { 'npm_install':
    command     => '/usr/bin/npm install',
    cwd         => $app_dir,
    user        => $app_user,
    environment => ["HOME=/home/${app_user}"],
    creates     => "${app_dir}/node_modules",
    require     => [
      Package['nodejs'],
      File["${app_dir}/package.json"],
    ],
  }

  # Create systemd service file
  file { '/etc/systemd/system/sample-app.service':
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    content => epp('sample_app/sample-app.service.epp', {
      'app_dir'   => $app_dir,
      'app_user'  => $app_user,
      'app_group' => $app_group,
      'app_port'  => $app_port,
    }),
    require => Exec['npm_install'],
    notify  => Exec['systemd_daemon_reload_sample_app'],
  }

  exec { 'systemd_daemon_reload_sample_app':
    command     => '/usr/bin/systemctl daemon-reload',
    refreshonly => true,
  }

  # Enable and start sample-app service
  service { 'sample-app':
    ensure    => running,
    enable    => true,
    require   => [
      File['/etc/systemd/system/sample-app.service'],
      Exec['systemd_daemon_reload_sample_app'],
      File[$log_dir],
    ],
    subscribe => File["${app_dir}/sample-app.js"],
  }
}
