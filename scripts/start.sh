#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Shared with llamacpp/docker-compose.yaml so Caddy can reach llama-server by
# name; created here if this script runs before scripts/start-llamacpp.sh does.
docker network inspect zero-trust-no-internet >/dev/null 2>&1 \
  || docker network create --internal zero-trust-no-internet

docker compose up -d
