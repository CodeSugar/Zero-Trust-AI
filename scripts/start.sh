#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Shared with llamacpp/docker-compose.yaml so ai-agent can reach llama-server
# by name; created here if this script runs before scripts/start-llamacpp.sh.
docker network inspect zero-trust-no-internet >/dev/null 2>&1 \
  || docker network create --internal zero-trust-no-internet

# Bind-mount sources for ai-agent's home and workspace; pre-create them so
# they're owned by the current user (docker would create them as root).
mkdir -p "$HOME/ai-agent/home" "$HOME/ai-agent/workspace"

docker compose up -d
