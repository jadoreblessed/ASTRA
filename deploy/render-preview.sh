#!/usr/bin/env bash
# Render runs the site, API and worker together; the first test also starts the signer.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

: "${DATABASE_URL:?Configure the dedicated preview database before starting}"
export NODE_ENV=production
signer_pid=
if [[ -n "${ASTRA_FIRST_TEST_WALLET:-}" ]]; then
  : "${MASTER_KEY:?Set the persistent key for the first test}"
  : "${VAULT_SEALED:?Set the sealed wallet for the first test}"
  : "${SIGNER_TOKEN:?Set the signer token for the first test}"
  export ASTRA_READ_ONLY=false
  export TRADING_ENABLED="${TRADING_ENABLED:-false}"
  export SOLANA_CLUSTER=mainnet-beta
  export MAX_ORDER_USD=2
  export MAX_TOTAL_SPEND_LAMPORTS=50000000
  export SIGNER_HOST=127.0.0.1
  export SIGNER_PORT=8081
  node server/dist/signer/service.js &
  signer_pid=$!
else
  export ASTRA_READ_ONLY=true
  export TRADING_ENABLED=false

  # The preview serves wallet-message login and never opens a vault.
  MASTER_KEY="$(node -p "require('node:crypto').randomBytes(32).toString('base64')")"
  SIGNER_TOKEN="$(node -p "require('node:crypto').randomBytes(32).toString('hex')")"
  export MASTER_KEY SIGNER_TOKEN
fi

HOST=127.0.0.1 PORT=8080 node server/dist/server.js &
api_pid=$!
node node_modules/next/dist/bin/next start -H 0.0.0.0 -p "${PORT:-10000}" &
web_pid=$!
processes=("$api_pid" "$web_pid")
if [[ -n "$signer_pid" ]]; then processes+=("$signer_pid"); fi
trap 'kill "${processes[@]}" 2>/dev/null || true' EXIT
trap 'exit 143' TERM
trap 'exit 130' INT
wait -n "${processes[@]}"
