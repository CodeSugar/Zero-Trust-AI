# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

Zero-Trust-AI is a local-first setup for running AI agents in air-gapped/zero-trust containers. It's two independent `docker compose` projects, cross-connected by one shared Docker network:

- `llamacpp/` — builds and runs a `llama.cpp` inference server (its own `docker-compose.yaml`).
- root `docker-compose.yml` — `ai-agent` (CLI coding agents: Claude Code, Qwen Code, OpenCode, pi-coding-agent, plus basic shell utilities) and `caddy` (reverse proxy).

## Commands

```
scripts/build.sh           # docker compose build ai-agent
scripts/start.sh           # bring up ai-agent + caddy (root stack)
scripts/start-llamacpp.sh          # bring up llama-server, temp=1.0 (general use)
scripts/start-llamacpp.sh coding   # same, but temp=0.6 (precise coding tasks)
scripts/terminal.sh        # docker compose exec ai-agent bash — join the running container
scripts/stop.sh            # stop both stacks (root + llamacpp)
```
`ai-agent` mounts the entire repo root at `/workspace` and runs as uid/gid 1000 (the image's built-in `node` user), so files it creates stay owned by the host user, not root.

### Networking (zero-trust by design)
Three networks, one of them shared across both compose projects:
- `zero-trust-no-internet` — `internal: true` (no outbound internet route at all). Declared `external: true` in **both** compose files since it's shared; `scripts/start.sh` and `scripts/start-llamacpp.sh` each create it (idempotently) if it doesn't exist yet, so either can run first. `ai-agent` and `llama-server` both join it; `caddy` joins it under the alias `llm.local`.
- `internet` (root compose only) — normal bridge network, only `caddy` joins it.
- `llamacpp`'s own `default` network — gives `llama-server` a normal route out, needed since it pulls its model from Hugging Face via `-hf` on first start.
- End result: from inside `ai-agent`, `curl http://llm.local` reaches Caddy (`caddy/Caddyfile`), which reverse-proxies to `llama-server:8080` — all without `ai-agent` itself ever having a route to the internet.

### llama.cpp server (`llamacpp/docker-compose.yaml`, separate stack)
Key things to know before touching `llamacpp/`:
- The `Dockerfile` builds `llama.cpp` from source with the ROCm/HIP backend targeting `gfx1201` (AMD Radeon AI PRO R9700 / RDNA4). It's built from source specifically because prebuilt ROCm images don't yet ship gfx1201 kernels.
- GPU passthrough runs under **WSL2**, not native Linux: there is no `/dev/kfd`/`/dev/dri` here. The GPU is reached via `/dev/dxg` plus `libdxcore.so`/`librocdxg.so` bridged in from the WSL host — see the comments at the top of `docker-compose.yaml` for the exact host paths that must exist before this will work.
- `ROCM_IMAGE` and `GPU_TARGETS` build args must stay in sync with the ROCm version installed on the WSL host.
- Model is pulled directly from Hugging Face via `-hf unsloth/Qwen3.6-27B-MTP-GGUF:UD-Q4_K_XL` (speculative decoding via its own MTP draft head, `--spec-type draft-mtp`) rather than a locally mounted `.gguf`. `LLAMA_CACHE=/models` caches the pull under the existing `./models` mount so it isn't re-downloaded on every restart — confirmed against upstream `common/hf-cache.cpp`: `LLAMA_CACHE` is used verbatim as the cache root, with `models--<org>--<repo>` subfolders, matching what's already there. The compose `command:` runs `llama-server` (not `llama-cli`, unlike the model's recommended example) so it stays up as a persistent HTTP service — verify `--spec-type`/`--spec-draft-n-max` are actually supported by the server binary in whatever llama.cpp ref gets built, since speculative-decoding flags sometimes land in the CLI first.
- HTTPS support for `-hf` pulls comes from `-DLLAMA_OPENSSL=ON` (upstream default, but silently disabled with only a build-time warning if `libssl-dev` isn't installed — it then fails at runtime with `error: HTTPS is not supported`). The old `-DLLAMA_CURL=ON`/`libcurl4-openssl-dev` approach is deprecated upstream and no longer used for downloads.
- Sampling temperature is `${LLAMA_TEMP:-1.0}`, overridden to `0.6` by `scripts/start-llamacpp.sh coding`.
- Models/cache live in `llamacpp/models/` in HuggingFace hub-cache layout (large `.gguf` binaries) and are git-ignored — never commit them.
