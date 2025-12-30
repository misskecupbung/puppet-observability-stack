#!/bin/bash
# Apply Splunk configuration using Puppet standalone mode

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODULE_PATH="${SCRIPT_DIR}/../modules"
MANIFEST="${SCRIPT_DIR}/../manifests/site.pp"

echo "Applying Splunk configuration..."
sudo puppet apply \
  --modulepath="${MODULE_PATH}" \
  --tags splunk,sample_app \
  "${MANIFEST}"

echo "Splunk installation complete!"
echo "Access Splunk at: http://$(hostname -I | awk '{print $1}'):8000"
