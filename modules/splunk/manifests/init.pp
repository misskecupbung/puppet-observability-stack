# Splunk Module
# Installs and configures Splunk Enterprise for log aggregation

class splunk (
  String $version           = '8.2.6',
  String $build             = 'a6fe1ee8894b',
  String $install_dir       = '/opt/splunk',
  String $user              = 'splunk',
  String $group             = 'splunk',
  Integer $web_port         = 8000,
  Integer $mgmt_port        = 8089,
  String $admin_user        = 'admin',
  String $admin_password    = 'ChangeMeNow123',  # Change in Hiera!
  String $log_monitor_path  = '/opt/splunk/var/log',
  String $source_type       = 'sampleapp',
) {

  $splunk_tarball = "splunk-${version}-${build}-Linux-x86_64.tgz"
  $splunk_url = "https://download.splunk.com/products/splunk/releases/${version}/linux/${splunk_tarball}"
  $download_path = "/tmp/${splunk_tarball}"

  # Install required packages
  package { ['wget', 'tar']:
    ensure => installed,
  }

  # Create splunk group
  group { $group:
    ensure => present,
  }

  # Create splunk user
  user { $user:
    ensure     => present,
    gid        => $group,
    shell      => '/bin/bash',
    home       => $install_dir,
    managehome => false,
    system     => true,
    require    => Group[$group],
  }

  # Download Splunk tarball
  exec { 'download_splunk':
    command => "/usr/bin/wget -O ${download_path} '${splunk_url}'",
    creates => $download_path,
    timeout => 1200,
    require => Package['wget'],
  }

  # Extract Splunk
  exec { 'extract_splunk':
    command => "/usr/bin/tar -xzf ${download_path} -C /opt",
    creates => $install_dir,
    require => [Exec['download_splunk'], Package['tar']],
  }

  # Set ownership of Splunk directory
  exec { 'chown_splunk':
    command     => "/usr/bin/chown -R ${user}:${group} ${install_dir}",
    refreshonly => true,
    subscribe   => Exec['extract_splunk'],
  }

  # Ensure install directory has correct ownership
  file { $install_dir:
    ensure  => directory,
    owner   => $user,
    group   => $group,
    require => Exec['extract_splunk'],
  }

  # Create log directory for monitoring
  file { ['/opt/splunk/var', $log_monitor_path]:
    ensure  => directory,
    owner   => $user,
    group   => $group,
    mode    => '2775',
    require => File[$install_dir],
  }

  # Create user-seed.conf for initial admin credentials
  file { "${install_dir}/etc/system/local":
    ensure  => directory,
    owner   => $user,
    group   => $group,
    mode    => '0755',
    require => Exec['extract_splunk'],
  }

  file { "${install_dir}/etc/system/local/user-seed.conf":
    ensure  => file,
    owner   => $user,
    group   => $group,
    mode    => '0600',
    content => "[user_info]\nUSERNAME = ${admin_user}\nPASSWORD = ${admin_password}\n",
    require => File["${install_dir}/etc/system/local"],
  }

  # Deploy inputs.conf for log monitoring
  file { "${install_dir}/etc/system/local/inputs.conf":
    ensure  => file,
    owner   => $user,
    group   => $group,
    mode    => '0644',
    content => epp('splunk/inputs.conf.epp', {
      'log_monitor_path' => $log_monitor_path,
      'source_type'      => $source_type,
    }),
    require => File["${install_dir}/etc/system/local"],
    notify  => Service['splunk'],
  }

  # Deploy systemd service file
  file { '/etc/systemd/system/splunk.service':
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    source  => 'puppet:///modules/splunk/splunk.service',
    require => Exec['extract_splunk'],
    notify  => Exec['systemd_daemon_reload_splunk'],
  }

  exec { 'systemd_daemon_reload_splunk':
    command     => '/usr/bin/systemctl daemon-reload',
    refreshonly => true,
  }

  # Accept license and enable boot-start
  exec { 'splunk_accept_license':
    command => "${install_dir}/bin/splunk start --accept-license --answer-yes --no-prompt",
    creates => "${install_dir}/var/run/splunk/splunkd.pid",
    user    => $user,
    require => [
      File["${install_dir}/etc/system/local/user-seed.conf"],
      Exec['chown_splunk'],
    ],
  }

  # Enable Splunk boot-start
  exec { 'splunk_enable_boot':
    command => "${install_dir}/bin/splunk enable boot-start -user ${user} --accept-license --answer-yes --no-prompt",
    unless  => '/usr/bin/test -f /etc/systemd/system/Splunkd.service',
    require => Exec['splunk_accept_license'],
  }

  # Ensure Splunk service is running
  service { 'splunk':
    ensure    => running,
    enable    => true,
    require   => [
      File['/etc/systemd/system/splunk.service'],
      Exec['systemd_daemon_reload_splunk'],
      Exec['splunk_accept_license'],
    ],
  }

  # Open firewall ports (if firewalld is running)
  exec { 'firewall_splunk_web':
    command => "/usr/bin/firewall-cmd --permanent --add-port=${web_port}/tcp && /usr/bin/firewall-cmd --reload",
    unless  => "/usr/bin/firewall-cmd --list-ports | /usr/bin/grep -q ${web_port}/tcp",
    onlyif  => '/usr/bin/systemctl is-active firewalld',
  }

  exec { 'firewall_splunk_mgmt':
    command => "/usr/bin/firewall-cmd --permanent --add-port=${mgmt_port}/tcp && /usr/bin/firewall-cmd --reload",
    unless  => "/usr/bin/firewall-cmd --list-ports | /usr/bin/grep -q ${mgmt_port}/tcp",
    onlyif  => '/usr/bin/systemctl is-active firewalld',
  }
}
