# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

Zero-Trust-AI is a local-first setup for running AI agents in air-gapped/zero-trust containers. It's two independent `docker compose` projects, cross-connected by one shared Docker network:

- `llamacpp/` — builds and runs a `llama.cpp` inference server (its own `docker-compose.yaml`), plus a one-off `model-downloader` service.
- root `docker-compose.yml` — `ai-agent` (CLI coding agents: Claude Code, Qwen Code, OpenCode, pi-coding-agent, plus basic shell utilities).

## Commands

```
scripts/build.sh                   # docker compose build ai-agent
scripts/terminal.sh                # bring up BOTH stacks (creating network/dirs) and join ai-agent
scripts/start.sh                   # bring up the root stack only (ai-agent)
scripts/start-llamacpp.sh          # bring up llama-server, temp=1.0 (general use)
scripts/start-llamacpp.sh coding   # same, but temp=0.6 (precise coding tasks)
scripts/downloadModel.sh <repo[:quant]>  # fetch a GGUF from HF into llamacpp/models/
scripts/bench-llamacpp.sh          # llama-bench grid (fa × batch × ubatch) on the GPU
scripts/stop.sh                    # stop both stacks (root + llamacpp)
```

### ai-agent mounts
`ai-agent` runs as uid/gid 1000 (the image's built-in `node` user) so created files stay owned by the host user. Three bind mounts:
- `~/ai-agent/home` → `/home/node` — persists agent configs/credentials outside the repo. Because it shadows the image's home, anything the image must provide at runtime goes elsewhere (e.g. the LLM-endpoint banner lives in `/etc/bash.bashrc`).
- `~/ai-agent/workspace` → `/workspace` — primary working dir.
- repo root → `/workspace2`.
`scripts/start.sh`/`scripts/terminal.sh` `mkdir -p` the two `~/ai-agent` dirs before `up` — if docker creates a missing bind source it ends up root-owned.

### Networking (zero-trust by design)
- `zero-trust-no-internet` — `internal: true` (no outbound route, and **published ports don't work** on it). Declared `external: true` in **both** compose files since it's shared; `scripts/start.sh`, `scripts/terminal.sh` and `scripts/start-llamacpp.sh` each create it (idempotently), so any can run first. `ai-agent` joins it; `llama-server` joins it **only** this network, under the alias `llm.local`.
- `llamacpp`'s `default` network (normal bridge, internet) — joined **only** by `model-downloader`, a profile-gated (`profiles: ["download"]`) one-off service run by `scripts/downloadModel.sh`. It shares the `./models` mount, so downloads land where the offline server reads them.
- End result: from inside `ai-agent`, `curl http://llm.local:8080` (or `http://llama-server:8080`) reaches the LLM; neither container has a route to the internet, and llama-server isn't reachable from the host at all.

### llama.cpp server (`llamacpp/docker-compose.yaml`, separate stack)
Key things to know before touching `llamacpp/`:
- The `Dockerfile` builds `llama.cpp` from source with the ROCm/HIP backend targeting `gfx1201` (AMD Radeon AI PRO R9700 / RDNA4). It's built from source specifically because prebuilt ROCm images don't yet ship gfx1201 kernels. `.github/workflows/publish-llamacpp.yml` (manual dispatch) builds the same Dockerfile and pushes to GHCR tagged with the `LLAMA_CPP_REF` it compiled (default: latest upstream release tag).
- GPU passthrough runs under **WSL2**, not native Linux: there is no `/dev/kfd`/`/dev/dri` here. The GPU is reached via `/dev/dxg` plus `libdxcore.so`/`librocdxg.so` bridged in from the WSL host — see the comments at the top of `docker-compose.yaml` for the exact host paths that must exist before this will work.
- `ROCM_IMAGE` and `GPU_TARGETS` build args must stay in sync with the ROCm version installed on the WSL host.
- The server starts with `--offline` and resolves `-hf <repo[:quant]>` purely against `LLAMA_CACHE=/models` (HF hub-cache layout, `models--<org>--<repo>` subfolders — confirmed against upstream `common/hf-cache.cpp`). Models get into that cache only via `scripts/downloadModel.sh`, which runs `llama-cli -hf … -n 0` in the internet-side `model-downloader` service (llama.cpp has no standalone downloader binary).
- The default model (`unsloth/Qwen3.6-27B-MTP-GGUF:UD-Q4_K_XL`) uses speculative decoding via its own MTP draft head (`--spec-type draft-mtp`). The compose `command:` runs `llama-server` (not `llama-cli`, unlike the model card's example) so it stays up as a persistent HTTP service — verify `--spec-type`/`--spec-draft-n-max`/`--offline` are actually supported by the server binary in whatever llama.cpp ref gets built, since such flags sometimes land in the CLI first.
- All launch knobs are env-parameterized (`LLAMA_HF_MODEL`, `LLAMA_NGL`, `LLAMA_FA`, `LLAMA_CTX`, `LLAMA_BATCH`, `LLAMA_UBATCH`, `LLAMA_TEMP`, `LLAMA_SPEC_DRAFT_N`) with defaults in the compose `command:`; users override via `llamacpp/.env` (git-ignored, template in `llamacpp/.env.example`). `scripts/bench-llamacpp.sh` sweeps llama-bench to find good values — note llama-bench cannot measure speculative decoding, so `LLAMA_SPEC_DRAFT_N` must be tuned against the live server. `scripts/start-llamacpp.sh` uses `up -d` (never `restart`) because only container re-creation applies changed env values.
- HTTPS support for `-hf` pulls comes from `-DLLAMA_OPENSSL=ON` (upstream default, but silently disabled with only a build-time warning if `libssl-dev` isn't installed — it then fails at runtime with `error: HTTPS is not supported`). The old `-DLLAMA_CURL=ON`/`libcurl4-openssl-dev` approach is deprecated upstream and no longer used for downloads.
- Models/cache live in `llamacpp/models/` in HuggingFace hub-cache layout (large `.gguf` binaries) and are git-ignored — never commit them.

### WSL network profiles (`wsl/`)
Windows-side Hyper-V firewall scripts (run as admin on Windows, not inside WSL) that cap the whole WSL VM: `wsl-net-none.ps1` (block all outbound), `wsl-net-local.ps1` (private ranges only), `wsl-net-all.ps1` (default allow). They share the rule-name prefix `ZeroTrustAI-WSL-` and each removes the others' rules first. See `wsl/README.md`.
