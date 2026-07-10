#!/usr/bin/env bash
# =============================================================================
# 02_build_image.sh — build the custom Isaac Sim image from ./Dockerfile.
#
# PREREQUISITE: log in to NVIDIA NGC once to pull the base image (free account):
#     docker login nvcr.io
#       Username: $oauthtoken          (this exact string)
#       Password: <your NGC API key>   (https://ngc.nvidia.com -> Setup -> API Key)
#
# The base image is ~15-20 GB: the first build is slow (pull), later builds cache.
# =============================================================================
set -euo pipefail

# 6.0.0 is required so the server matches WebRTC Streaming Client 2.0.0.
ISAACSIM_VERSION="${ISAACSIM_VERSION:-6.0.0}"
IMAGE_TAG="${IMAGE_TAG:-isaac-sim-dev-dongyun:${ISAACSIM_VERSION}}"

echo "=============================================================="
echo " Building : ${IMAGE_TAG}"
echo " From base: nvcr.io/nvidia/isaac-sim:${ISAACSIM_VERSION}"
echo "=============================================================="

if [ ! -f Dockerfile ]; then
    echo "ERROR: Dockerfile not found in $(pwd). Run this from the folder that contains it." >&2
    exit 1
fi

docker build \
    --build-arg ISAACSIM_VERSION="${ISAACSIM_VERSION}" \
    -t "${IMAGE_TAG}" \
    -f Dockerfile \
    .

echo
echo "Done: ${IMAGE_TAG}"
echo "Verify: docker images | grep isaac-sim-dev"
echo "Next  : ./03_run_container.sh"
