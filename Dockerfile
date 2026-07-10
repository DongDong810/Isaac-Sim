# =============================================================================
# Dockerfile — Isaac Sim (streaming) + small developer conveniences.
# Starts from NVIDIA's official Isaac Sim image (simulator, RTX renderer, WebRTC
# livestream extensions included). Your code is bind-mounted at runtime, not
# copied in — so host edits appear live inside the container.
# =============================================================================

# 6.0.0 is REQUIRED to match WebRTC Streaming Client 2.0.0. 4.5's livestream is a
# different protocol and does NOT interoperate (black screen / ~15s disconnects).
ARG ISAACSIM_VERSION=6.0.0
FROM nvcr.io/nvidia/isaac-sim:${ISAACSIM_VERSION}

# 6.0 base images default to a non-root user; switch to root so apt works at build
# time and bind-mounts stay writable at runtime.
USER root

# Kit refuses to run as root without OMNI_KIT_ALLOW_ROOT=1. Accept EULA
# non-interactively so runheadless.sh doesn't stop at the license prompt.
ENV OMNI_KIT_ALLOW_ROOT=1 \
    ACCEPT_EULA=Y \
    PRIVACY_CONSENT=Y \
    DEBIAN_FRONTEND=noninteractive

# ---- Developer conveniences -------------------------------------------------
RUN apt-get update && apt-get install -y --no-install-recommends \
        git vim tmux curl wget \
    && rm -rf /var/lib/apt/lists/*

# ---- Claude Code CLI (self-contained binary at /root/.local/bin/claude) ------
RUN curl -fsSL https://claude.ai/install.sh | bash
# Make `claude` resolvable in both non-shell exec (ENV) and interactive bash (.bashrc).
ENV PATH=/root/.local/bin:$PATH
RUN echo 'export PATH="$HOME/.local/bin:$PATH"' >> /root/.bashrc

# ---- Workspace mount point (code bind-mounted here at runtime) ---------------
WORKDIR /workspace
