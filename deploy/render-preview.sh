#!/usr/bin/env bash
# Render runs the public Next.js site and its local market-data API together.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

: "${DATABASE_URL:?Configure the dedicated preview database before starting}"
export NODE_ENV=production
export ASTRA_READ_ONLY=true
export TRADING_ENABLED=false

# These are placeholders required by shared configuration. The read-only API
# does not load a vault, serve login routes, or start a transaction signer.
MASTER_KEY="$(node -p "require('node:crypto').randomBytes(32).toString('base64')")"
SIGNER_TOKEN="$(node -p "require('node:crypto').randomBytes(32).toString('hex')")"
export MASTER_KEY SIGNER_TOKEN

HOST=127.0.0.1 PORT=8080 node server/dist/server.js &
api_pid=$!
node node_modules/next/dist/bin/next start -H 0.0.0.0 -p "${PORT:-10000}" &
web_pid=$!
trap 'kill "$api_pid" "$web_pid" 2>/dev/null || true' EXIT
trap 'exit 143' TERM
trap 'exit 130' INT
wait -n "$api_pid" "$web_pid"
