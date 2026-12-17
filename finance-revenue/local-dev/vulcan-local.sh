#!/usr/bin/env bash
# Run vulcan against the local dev Postgres. Usage: ./local-dev/vulcan-local.sh plan --auto-apply
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
export DATAOS_SECRET_DIR="$HERE/local-dev/secrets"
export DATAOS_TENANT_ID="${DATAOS_TENANT_ID:-localdev}"
VULCAN="${VULCAN:-/Users/akshaychame/.local/share/vulcan-venv/bin/vulcan}"
cd "$HERE"
exec "$VULCAN" --gateway local "$@"
