#!/usr/bin/env bash
# Run Vulcan locally for marketing-engagement against the local dev Postgres (127.0.0.1:55432, db marketing_dev).
# Usage: ./run-local.sh plan --auto-apply --no-prompts | test | audit | run --ignore-cron | ...
#
# config.yaml keeps the `default` gateway = depot dataos://analyticspg (used when deployed). A depot gateway is
# resolved when the config loads, so we point DATAOS_SECRET_DIR at ./local-depot (a stub depot file that points
# at the local Postgres, no password) and set a dummy DATAOS_TENANT_ID. All commands use --gateway local.
set -euo pipefail
cd "$(dirname "$0")"
export DATAOS_SECRET_DIR="$PWD/local-depot"
export DATAOS_TENANT_ID="${DATAOS_TENANT_ID:-local}"
VULCAN="${VULCAN:-/Users/akshaychame/.local/share/vulcan-venv/bin/vulcan}"
exec "$VULCAN" --gateway local "$@"
