#!/usr/bin/env bash
# bench-llamacpp.sh — sweep llama-bench over the llama-server tuning knobs
# (flash attention, batch, ubatch) on the actual GPU and print the t/s table.
# Copy the winning values into llamacpp/.env (see llamacpp/.env.example).
#
# Usage: scripts/bench-llamacpp.sh [/models/<path-inside-container>.gguf]
# Without an argument, the first .gguf found under llamacpp/models/ is used
# (download one first with scripts/downloadModel.sh).
#
# Note: llama-bench measures raw prompt-processing (pp) and generation (tg)
# throughput; it can NOT exercise MTP speculative decoding. Tune
# LLAMA_SPEC_DRAFT_N separately by timing real requests against the server.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if [[ $# -ge 1 ]]; then
  MODEL="$1"
else
  GGUF="$(find llamacpp/models -type f -name '*.gguf' 2>/dev/null | sort | head -n1 || true)"
  if [[ -z "$GGUF" ]]; then
    echo "No .gguf under llamacpp/models/ — run scripts/downloadModel.sh <hf-repo[:quant]> first." >&2
    exit 1
  fi
  MODEL="/models/${GGUF#llamacpp/models/}"
fi

echo "Benchmarking $MODEL"
echo "Grid: -fa 0,1  ×  -b 512,1024,2048  ×  -ub 128,256,512   (pp2048 / tg128)"
echo

# `run` on the llama-server service inherits its GPU passthrough devices,
# mounts and env; llama-bench expands comma-separated values into a full grid.
docker compose -f llamacpp/docker-compose.yaml run --rm \
  --entrypoint llama-bench llama-server \
  -m "$MODEL" \
  -ngl 99 \
  -fa 0,1 \
  -b 512,1024,2048 \
  -ub 128,256,512 \
  -p 2048 \
  -n 128

echo
echo "Pick the row with the best pp/tg and set LLAMA_FA / LLAMA_BATCH / LLAMA_UBATCH in llamacpp/.env"
