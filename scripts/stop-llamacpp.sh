#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Stop and remove the llama-server container.
# -v keeps the mounted volumes (./models) untouched on the host.
docker compose -f llamacpp/docker-compose.yaml down
