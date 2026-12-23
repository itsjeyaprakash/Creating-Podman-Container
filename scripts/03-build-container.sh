#!/bin/bash
set -Eeuo pipefail

WORKDIR="${CI_PROJECT_DIR:-$(pwd)}"
TAR_FILE="${ROOTFS_OUTPUT_DIR:-/home/gitlab-runner/rootfs-output}/rhel9-rootfs.tar"

IMAGE_NAME="rhel9-custom:${CI_COMMIT_SHORT_SHA:-latest}"

echo "Building RHEL 9 container image..."

# Verify rootfs TAR exists
if [[ ! -f "$TAR_FILE" ]]; then
    echo "ERROR: Rootfs TAR not found: $TAR_FILE"
    exit 1
fi

echo "Rootfs TAR: $TAR_FILE"
echo "Image name: $IMAGE_NAME"

BUILD_DIR="$(mktemp -d "$WORKDIR/.container-build.XXXXXX")"

cleanup() {
    rm -rf -- "$BUILD_DIR"
}
trap cleanup EXIT

cp -- "$TAR_FILE" "$BUILD_DIR/rhel9-rootfs.tar"
cp -- "$WORKDIR/Containerfile" "$BUILD_DIR/Containerfile"

podman build \
    --format docker \
    -t "$IMAGE_NAME" \
    -f "$BUILD_DIR/Containerfile" \
    "$BUILD_DIR"

echo "Image build completed successfully!"

podman image inspect "$IMAGE_NAME" >/dev/null
podman images "$IMAGE_NAME"

