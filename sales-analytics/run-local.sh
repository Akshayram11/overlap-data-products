#!/usr/bin/env bash
# Run the sales-analytics project against the local dev Postgres (127.0.0.1:55432, database sales_dev, trust auth).
# Usage: ./run-local.sh <vulcan args...>        e.g. ./run-local.sh plan --auto-apply
# Override the CLI path with VULCAN=... and the Postgres port with SALES_PG_PORT=...
set -euo pipefail
cd "$(dirname "$0")"
VULCAN="${VULCAN:-/Users/akshaychame/.local/share/vulcan-venv/bin/vulcan}"
# The committed default gateway is a depot (dataos://analyticspg). Vulcan resolves every gateway at load time,
# so point the depot secret dir at the local stand-in file (no credentials in it).
export DATAOS_SECRET_DIR="${DATAOS_SECRET_DIR:-$PWD/local-secrets}"
export DATAOS_TENANT_ID="${DATAOS_TENANT_ID:-local}"
exec "$VULCAN" --gateway local "$@"
