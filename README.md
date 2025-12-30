# Puppet Monitoring Stack

This repository contains Puppet modules to automate the installation and configuration of:
- **Prometheus** - Time-series monitoring database
- **Splunk** - Log aggregation and analysis platform
- **Sample Application** - Node.js application that generates metrics and logs

## Directory Structure

```
puppet-monitoring-stack/
├── manifests/
│   └── site.pp                 # Main site manifest
├── modules/
│   ├── prometheus/
│   │   ├── manifests/
│   │   │   └── init.pp
│   │   ├── files/
│   │   │   └── prometheus.service
│   │   └── templates/
│   │       └── prometheus.yml.epp
│   ├── splunk/
│   │   ├── manifests/
│   │   │   └── init.pp
│   │   ├── files/
│   │   │   └── splunk.service
│   │   └── templates/
│   │       └── inputs.conf.epp
│   └── sample_app/
│       ├── manifests/
│       │   └── init.pp
│       ├── files/
│       │   ├── sample-app.js
│       │   └── package.json
│       └── templates/
│           └── sample-app.service.epp
└── hiera/
    └── common.yaml
```

## Prerequisites

- Puppet 7.x or later
- RHEL/CentOS/Amazon Linux 2023 (uses dnf package manager)
- Root/sudo access

## Usage

### On Puppet Master

1. Copy the modules to your Puppet modules directory:
```bash
cp -r modules/* /etc/puppetlabs/code/environments/production/modules/
```

2. Copy the manifests:
```bash
cp manifests/site.pp /etc/puppetlabs/code/environments/production/manifests/
```

3. Configure Hiera data in `/etc/puppetlabs/code/environments/production/data/`

### On Puppet Agent (Standalone Mode)

```bash
# Apply Prometheus configuration
sudo puppet apply --modulepath=./modules manifests/site.pp --tags prometheus

# Apply Splunk configuration
sudo puppet apply --modulepath=./modules manifests/site.pp --tags splunk

# Apply Sample App configuration
sudo puppet apply --modulepath=./modules manifests/site.pp --tags sample_app

# Apply all
sudo puppet apply --modulepath=./modules manifests/site.pp
```

## Configuration

### Prometheus Node
Set in Hiera or node definition:
```yaml
prometheus::splunk_instance_ip: '10.0.1.100'  # Private IP of Splunk instance
```

### Splunk Node
The Splunk module will:
- Create splunk user and group
- Download and install Splunk 8.2.6
- Configure log monitoring for `/opt/splunk/var/log`
- Start Splunk service

## Ports

| Service | Port |
|---------|------|
| Prometheus | 9090 |
| Splunk Web | 8000 |
| Sample App | 3005 |

## Security Notes

- Update firewall rules to allow required ports
- Change default passwords in production
- Use Puppet Vault or Hiera eyaml for sensitive data
