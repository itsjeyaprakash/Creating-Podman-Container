#!/bin/bash
set -Eeuo pipefail

echo "Checking prerequisites..."

# Check if running as root
if [[ "$EUID" -ne 0 ]]; then
    echo "ERROR: Please run this script as root or using sudo"
    exit 1
fi

# Required packages
REQUIRED_PACKAGES=(podman buildah)

# Install only missing packages
for package in "${REQUIRED_PACKAGES[@]}"; do
    if rpm -q "$package" &>/dev/null; then
        echo "[OK] $package is already installed. Skipping..."
    else
        echo "[INFO] $package is not installed. Installing..."
        dnf install -y "$package"
    fi
done

# Verify installations
echo ""
echo "Verifying installed packages..."

for package in "${REQUIRED_PACKAGES[@]}"; do
    if rpm -q "$package" &>/dev/null; then
        echo "[OK] $package is installed"
    else
        echo "[ERROR] $package installation failed"
        exit 1
    fi
done

# Display versions
echo ""
podman --version
buildah --version
dnf --version

echo ""
echo "Prerequisite validation successful"
