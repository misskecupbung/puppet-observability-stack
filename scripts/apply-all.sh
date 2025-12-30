#!/bin/bash
# Apply all monitoring stack configurations using Puppet standalone mode

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODULE_PATH="${SCRIPT_DIR}/../modules"
MANIFEST="${SCRIPT_DIR}/../manifests/site.pp"

echo "Applying full monitoring stack configuration..."
sudo puppet apply \
  --modulepath="${MODULE_PATH}" \
  "${MANIFEST}"

echo "Monitoring stack installation complete!"
echo ""
echo "Access points:"
echo "  Prometheus: http://$(hostname -I | awk '{print $1}'):9090"
echo "  Splunk:     http://$(hostname -I | awk '{print $1}'):8000"
echo "  Sample App: http://$(hostname -I | awk '{print $1}'):3005"
