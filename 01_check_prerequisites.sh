#!/usr/bin/env bash
# =============================================================================
# 01_check_prerequisites.sh — verify the GPU server can run Isaac Sim streaming.
# Run FIRST, on the server host (not your laptop). Exit 0 = ready to build.
# Checks: OS, NVIDIA driver+GPU, Docker, NVIDIA Container Toolkit.
# =============================================================================
set -uo pipefail

GREEN=$'\033[0;32m'; RED=$'\033[0;31m'; YEL=$'\033[0;33m'; NC=$'\033[0m'
pass() { echo "  ${GREEN}[PASS]${NC} $1"; }
fail() { echo "  ${RED}[FAIL]${NC} $1"; }
warn() { echo "  ${YEL}[WARN]${NC} $1"; }
hdr()  { echo; echo "== $1 =="; }

CRITICAL_FAIL=0

# Data-center GPUs lacking RT Cores + NVENC — Isaac Sim can't render/stream on these.
NO_RTX_REGEX='A100|A800|H100|H800|H200|B100|B200|GB200|V100'

# ---- [1] Operating system ---------------------------------------------------
hdr "[1] Operating system"
if [ -r /etc/os-release ]; then
    . /etc/os-release
    echo "  Detected: ${PRETTY_NAME:-unknown}"
    case "${VERSION_ID:-}" in
        22.04|24.04) pass "Ubuntu ${VERSION_ID} is supported" ;;
        *)           warn "Isaac Sim is best tested on Ubuntu 22.04 / 24.04" ;;
    esac
else
    warn "Cannot read /etc/os-release"
fi

# ---- [2] NVIDIA driver + GPU ------------------------------------------------
hdr "[2] NVIDIA driver & GPU"
if command -v nvidia-smi >/dev/null 2>&1; then
    DRIVER=$(nvidia-smi --query-gpu=driver_version --format=csv,noheader | head -n1)
    pass "nvidia-smi found (driver ${DRIVER})"
    echo "  GPUs on this host:"
    nvidia-smi --query-gpu=index,name,memory.total --format=csv,noheader | sed 's/^/    - /'

    GPU_NAMES=$(nvidia-smi --query-gpu=name --format=csv,noheader)
    if echo "${GPU_NAMES}" | grep -Eq "${NO_RTX_REGEX}"; then
        fail "This GPU has NO RT Cores / NVENC -> rendering & streaming NOT supported"
        warn "Use an RTX-class card or an L40 / L40S"
        CRITICAL_FAIL=1
    else
        pass "GPU looks RTX-class (RT Cores + NVENC expected; final NVENC check runs in-container later)"
    fi
else
    fail "nvidia-smi not found -> install the NVIDIA driver first"
    CRITICAL_FAIL=1
fi

# ---- [3] Docker Engine ------------------------------------------------------
hdr "[3] Docker Engine"
if command -v docker >/dev/null 2>&1; then
    pass "docker found ($(docker --version))"
    if docker info >/dev/null 2>&1; then
        pass "Docker daemon running and reachable"
    else
        fail "Docker daemon not reachable"
        echo "       Fix: sudo usermod -aG docker \$USER (re-login), or use sudo"
        CRITICAL_FAIL=1
    fi
else
    fail "docker not found -> install Docker Engine"
    CRITICAL_FAIL=1
fi

# ---- [4] NVIDIA Container Toolkit -------------------------------------------
hdr "[4] NVIDIA Container Toolkit (GPU visible inside containers)"
if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
    # Throwaway container = most reliable end-to-end check.
    if docker run --rm --gpus all ubuntu:22.04 nvidia-smi -L >/dev/null 2>&1; then
        pass "Docker can access the GPU (--gpus all works)"
    else
        fail "Docker cannot access the GPU -> install/configure nvidia-container-toolkit"
        echo "       sudo nvidia-ctk runtime configure --runtime=docker && sudo systemctl restart docker"
        CRITICAL_FAIL=1
    fi
else
    warn "Skipped (Docker not available above)"
fi

# ---- Summary ----------------------------------------------------------------
hdr "Summary"
if [ "${CRITICAL_FAIL}" -eq 0 ]; then
    echo "  ${GREEN}All critical checks passed. Ready to build the image.${NC}"
else
    echo "  ${RED}Some critical checks failed. Fix the [FAIL] items above first.${NC}"
fi
exit "${CRITICAL_FAIL}"
