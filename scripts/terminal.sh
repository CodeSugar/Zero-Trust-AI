#!/usr/bin/env bash
# Bring up everything the agent needs (llama-server + ai-agent), then join the
# ai-agent container.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Shared internal network — created here if this is the first script to run.
docker network inspect zero-trust-no-internet >/dev/null 2>&1 \
  || docker network create --internal zero-trust-no-internet

# Bind-mount sources for ai-agent's home and workspace; pre-create them so
# they're owned by the current user (docker would create them as root).
mkdir -p "$HOME/ai-agent/home" "$HOME/ai-agent/workspace"

docker compose -f llamacpp/docker-compose.yaml up -d
docker compose up -d
docker compose exec ai-agent bash
