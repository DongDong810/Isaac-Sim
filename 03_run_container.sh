#!/usr/bin/env bash
# =============================================================================
# 03_run_container.sh — launch the Isaac Sim streaming container (long-lived).
#
# Two streaming-specific requirements on top of the usual run style:
#   1. --network=host   WebRTC does NOT work through Docker's bridge + -p mapping,
#                       so we share the host network stack (no -p flags).
#   2. ACCEPT_EULA / PRIVACY_CONSENT   required by Isaac Sim.
#
# GPU: expose EXACTLY ONE GPU with --gpus "device=N". Do NOT set
# CUDA_VISIBLE_DEVICES inside the container — it desyncs CUDA vs Vulkan
# enumeration and breaks the WebRTC encoder.
#
# Starts detached; then `docker exec` in and start the stream by hand (see README).
# =============================================================================
set -euo pipefail

# ---- Config (override via env vars) -----------------------------------------
IMAGE_TAG="${IMAGE_TAG:-isaac-sim-dev-dongyun:6.0.0}"
CONTAINER_NAME="${CONTAINER_NAME:-dongyun_isaacsim_6}"
GPU_DEVICE="${GPU_DEVICE:-5}"                                 # single GPU (nvidia-smi index)
WORKSPACE_HOST="${WORKSPACE_HOST:-/media/ssd1/users/dongyun}" # your code -> /workspace
LUSTRE_HOST="${LUSTRE_HOST:-/media/lustre}"                   # shared data -> /workspace/_lustre

# Remove any stale container with the same name (only touches yours).
docker rm -f "${CONTAINER_NAME}" 2>/dev/null || true

echo "Launching '${CONTAINER_NAME}' on GPU ${GPU_DEVICE} from ${IMAGE_TAG} ..."

docker run -tid \
    --gpus "device=${GPU_DEVICE}" \
    --network=host \
    --ipc=host \
    -e ACCEPT_EULA=Y \
    -e PRIVACY_CONSENT=Y \
    -v "${WORKSPACE_HOST}:/workspace" \
    -v "${LUSTRE_HOST}:/workspace/_lustre" \
    --name "${CONTAINER_NAME}" \
    --entrypoint bash \
    "${IMAGE_TAG}"

echo
echo "Container is up (GPU ${GPU_DEVICE} only). Next — start streaming:"
echo "  docker exec -it ${CONTAINER_NAME} bash"
echo "  cd /isaac-sim && ./runheadless.sh \\"
echo "    --/exts/omni.kit.livestream.app/primaryStream/publicIp=100.119.129.83 \\"
echo "    --/exts/omni.kit.livestream.app/primaryStream/signalPort=49100 \\"
echo "    --/exts/omni.kit.livestream.app/primaryStream/streamPort=47998"
echo "  # then connect WebRTC Streaming Client 2.0.0 to 100.119.129.83"
