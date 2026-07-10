#!/usr/bin/env bash
# downloadModel.sh — fetch a GGUF model from Hugging Face into llamacpp/models/
# via the `model-downloader` one-off service, the only container in the stack
# with internet access. llama-server itself runs --offline and reads the same
# /models cache, so this is the ONLY way models get in.
#
# Usage:   scripts/downloadModel.sh <hf-repo[:quant]>
# Example: scripts/downloadModel.sh unsloth/Qwen3.6-27B-MTP-GGUF:UD-Q4_K_XL
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

MODEL="${1:?Usage: $0 <hf-repo[:quant]>   e.g. unsloth/Qwen3.6-27B-MTP-GGUF:UD-Q4_K_XL}"

# llama.cpp ships no standalone downloader, so run llama-cli CPU-only with
# zero tokens to generate: it pulls the model into LLAMA_CACHE (/models) and
# exits. -no-cnv keeps it out of interactive chat mode; --no-warmup skips the
# warmup pass after loading.
docker compose -f llamacpp/docker-compose.yaml run --rm \
  --entrypoint llama-cli model-downloader \
  -hf "$MODEL" -ngl 0 -no-cnv --no-warmup -n 0 -p ""

echo "✓ Model cached under llamacpp/models/ — llama-server (offline) can now use it."
echo "  To serve it, set LLAMA_HF_MODEL=$MODEL in llamacpp/.env and run scripts/start-llamacpp.sh"
