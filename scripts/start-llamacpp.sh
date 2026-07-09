#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Shared with the root docker-compose.yml so Caddy can reach llama-server by
# name; created here if this script runs before scripts/start.sh does.
docker network inspect zero-trust-no-internet >/dev/null 2>&1 \
  || docker network create --internal zero-trust-no-internet

if [[ "${1:-}" == "coding" ]]; then
  export LLAMA_TEMP=0.6
fi

# Restart the same named container (llama-server) instead of creating a new one.
# If the container does not exist yet, fall back to up -d to create it.
docker compose -f llamacpp/docker-compose.yaml restart \
  || docker compose -f llamacpp/docker-compose.yaml up -d
