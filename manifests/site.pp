# Main site manifest for monitoring stack
# Apply based on node classification or roles

node default {
  notify { 'Default node - no configuration applied': }
}

# Prometheus/Grafana monitoring server
node /^prometheus/ {
  include sample_app
  include prometheus
}

# Splunk logging server
node /^splunk/ {
  include sample_app
  include splunk
}

# For standalone testing - apply all to single node
node 'monitoring-all-in-one' {
  include sample_app
  include prometheus
  include splunk
}
