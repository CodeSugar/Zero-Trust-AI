#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Shared with the root docker-compose.yml so ai-agent can reach llama-server
# by name; created here if this script runs before scripts/start.sh does.
docker network inspect zero-trust-no-internet >/dev/null 2>&1 \
  || docker network create --internal zero-trust-no-internet

if [[ "${1:-}" == "coding" ]]; then
  export LLAMA_TEMP=0.6
fi

# `up -d` (not `restart`): recreates the container only when its config
# changed, which is what actually applies LLAMA_TEMP / llamacpp/.env values.
docker compose -f llamacpp/docker-compose.yaml up -d
