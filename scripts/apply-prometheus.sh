#!/bin/bash
# Apply Prometheus configuration using Puppet standalone mode

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODULE_PATH="${SCRIPT_DIR}/../modules"
MANIFEST="${SCRIPT_DIR}/../manifests/site.pp"

echo "Applying Prometheus configuration..."
sudo puppet apply \
  --modulepath="${MODULE_PATH}" \
  --tags prometheus,sample_app \
  "${MANIFEST}"

echo "Prometheus installation complete!"
echo "Access Prometheus at: http://$(hostname -I | awk '{print $1}'):9090"
