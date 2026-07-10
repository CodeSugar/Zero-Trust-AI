# Zero-Trust-AI

A local-first solution for running AI agents in zero-trust, air-gapped containers.

Two `docker compose` stacks joined by one shared **internal** Docker network
(`zero-trust-no-internet`, no route out):

- **`llamacpp/`** — `llama-server` (llama.cpp, ROCm/HIP, built for gfx1201 under
  WSL2). Runs `--offline`, only on the internal network, no published ports.
- **root** — `ai-agent` (Claude Code, Qwen Code, OpenCode, pi-coding-agent).
  Also internal-network-only: the agents can reach the LLM but not the internet.

The only container that ever touches the internet is the one-off
`model-downloader` used by `scripts/downloadModel.sh`.

## Quick start

```bash
scripts/downloadModel.sh unsloth/Qwen3.6-27B-MTP-GGUF:UD-Q4_K_XL  # fetch a model (one-time)
scripts/terminal.sh                                               # start everything + open a shell
```

Inside the `ai-agent` shell the LLM is at **`http://llm.local:8080`**
(OpenAI-compatible API under `/v1`); a banner reminds you on every shell.

## Scripts

| Script | Purpose |
|---|---|
| `scripts/terminal.sh` | Start llama-server + ai-agent (creating networks/dirs as needed) and join the ai-agent container |
| `scripts/downloadModel.sh <repo[:quant]>` | Download a GGUF from Hugging Face into `llamacpp/models/` (the only internet-enabled path) |
| `scripts/start.sh` / `scripts/stop.sh` | Bring the stacks up / stop both |
| `scripts/start-llamacpp.sh [coding]` | (Re)start llama-server; `coding` sets temperature 0.6 |
| `scripts/bench-llamacpp.sh` | llama-bench grid (flash-attn × batch × ubatch) on your GPU — copy winners into `llamacpp/.env` |
| `scripts/build.sh` | Build the ai-agent image |

## Tuning the server

All llama-server knobs (`LLAMA_HF_MODEL`, `LLAMA_CTX`, `LLAMA_BATCH`,
`LLAMA_UBATCH`, `LLAMA_FA`, `LLAMA_NGL`, `LLAMA_TEMP`, `LLAMA_SPEC_DRAFT_N`)
are env-overridable: copy `llamacpp/.env.example` to `llamacpp/.env` (git-ignored)
and set values there — `scripts/bench-llamacpp.sh` tells you which ones win on
your hardware.

## ai-agent mounts

| Host | Container | Purpose |
|---|---|---|
| `~/ai-agent/home` | `/home/node` | Agent configs/credentials (`.claude`, `.qwen`, …), persisted outside the repo |
| `~/ai-agent/workspace` | `/workspace` | Primary workspace (default working dir) |
| this repo | `/workspace2` | The Zero-Trust-AI repo itself |

## WSL-level kill switch

`wsl/` has three Windows-side (Hyper-V firewall) profiles that cap the whole
WSL VM regardless of what runs inside it: `wsl-net-none.ps1` (no network),
`wsl-net-local.ps1` (LAN only), `wsl-net-all.ps1` (default). See
[`wsl/README.md`](wsl/README.md).

## CI

`.github/workflows/publish-llamacpp.yml` (manual dispatch) builds the llama.cpp
ROCm image and pushes it to GHCR tagged with the llama.cpp ref it compiled
(e.g. `b6100`); leave the input empty to build the latest upstream release.
