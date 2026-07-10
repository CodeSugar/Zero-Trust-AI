# =============================================================================
# ai-agent: dev/tooling container bundling CLI coding agents.
# Runs as uid/gid 1000 (the image's built-in "node" user) so files written to
# the bind-mounted /workspace stay owned by the host's regular user.
# =============================================================================
FROM node:22-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
        curl wget python3 python3-pip jq git ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN npm install -g \
        @anthropic-ai/claude-code \
        @qwen-code/qwen-code \
        opencode-ai \
    && npm install -g --ignore-scripts @earendil-works/pi-coding-agent

WORKDIR /workspace
RUN chown node:node /workspace

# Show the LLM route on every interactive shell. Lives in /etc/bash.bashrc
# (not ~/.bashrc) because /home/node is shadowed by the ~/ai-agent/home bind
# mount at runtime.
RUN printf '\necho "LLM endpoint: http://llm.local:8080  (llama.cpp server, OpenAI-compatible API at /v1)"\n' \
        >> /etc/bash.bashrc

USER node

CMD ["bash"]
