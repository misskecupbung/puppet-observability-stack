# Prometheus Module
# Installs and configures Prometheus time-series database

class prometheus (
  String $version              = '2.52.0',
  String $install_dir          = '/opt/prometheus',
  String $config_dir           = '/etc/prometheus',
  String $data_dir             = '/var/lib/prometheus',
  String $user                 = 'prometheus',
  String $group                = 'prometheus',
  Integer $port                = 9090,
  String $splunk_instance_ip   = 'localhost',
  Integer $scrape_interval     = 15,
  Integer $sample_app_port     = 3005,
) {

  $prometheus_tarball = "prometheus-${version}.linux-amd64.tar.gz"
  $prometheus_url = "https://github.com/prometheus/prometheus/releases/download/v${version}/${prometheus_tarball}"
  $download_path = "/tmp/${prometheus_tarball}"

  # Create prometheus group
  group { $group:
    ensure => present,
  }

  # Create prometheus user
  user { $user:
    ensure     => present,
    gid        => $group,
    shell      => '/bin/false',
    home       => $install_dir,
    managehome => false,
    system     => true,
    require    => Group[$group],
  }

  # Download Prometheus tarball
  exec { 'download_prometheus':
    command => "/usr/bin/curl -L -o ${download_path} ${prometheus_url}",
    creates => $download_path,
    timeout => 600,
  }

  # Extract Prometheus
  exec { 'extract_prometheus':
    command => "/usr/bin/tar -xzf ${download_path} -C /tmp",
    creates => "/tmp/prometheus-${version}.linux-amd64",
    require => Exec['download_prometheus'],
  }

  # Move Prometheus to install directory
  exec { 'move_prometheus':
    command => "/usr/bin/mv /tmp/prometheus-${version}.linux-amd64 ${install_dir}",
    creates => $install_dir,
    require => Exec['extract_prometheus'],
  }

  # Set ownership of install directory
  file { $install_dir:
    ensure  => directory,
    owner   => $user,
    group   => $group,
    recurse => true,
    require => [Exec['move_prometheus'], User[$user]],
  }

  # Create config directory
  file { $config_dir:
    ensure => directory,
    owner  => $user,
    group  => $group,
    mode   => '0755',
  }

  # Create data directory
  file { $data_dir:
    ensure => directory,
    owner  => $user,
    group  => $group,
    mode   => '0755',
  }

  # Deploy prometheus configuration
  file { "${config_dir}/prometheus.yml":
    ensure  => file,
    owner   => $user,
    group   => $group,
    mode    => '0644',
    content => epp('prometheus/prometheus.yml.epp', {
      'scrape_interval'   => $scrape_interval,
      'sample_app_port'   => $sample_app_port,
      'splunk_instance_ip' => $splunk_instance_ip,
    }),
    require => File[$config_dir],
    notify  => Service['prometheus'],
  }

  # Deploy systemd service file
  file { '/etc/systemd/system/prometheus.service':
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    source  => 'puppet:///modules/prometheus/prometheus.service',
    require => [File[$install_dir], File[$config_dir], File[$data_dir]],
    notify  => Exec['systemd_daemon_reload_prometheus'],
  }

  exec { 'systemd_daemon_reload_prometheus':
    command     => '/usr/bin/systemctl daemon-reload',
    refreshonly => true,
  }

  # Enable and start Prometheus service
  service { 'prometheus':
    ensure    => running,
    enable    => true,
    require   => [
      File['/etc/systemd/system/prometheus.service'],
      Exec['systemd_daemon_reload_prometheus'],
      File["${config_dir}/prometheus.yml"],
    ],
  }

  # Open firewall port (if firewalld is running)
  exec { 'firewall_prometheus':
    command => "/usr/bin/firewall-cmd --permanent --add-port=${port}/tcp && /usr/bin/firewall-cmd --reload",
    unless  => "/usr/bin/firewall-cmd --list-ports | /usr/bin/grep -q ${port}/tcp",
    onlyif  => '/usr/bin/systemctl is-active firewalld',
  }
}
