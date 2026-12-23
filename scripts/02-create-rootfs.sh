#!/bin/bash
set -Eeuo pipefail

# Container hostname
CONTAINER_HOSTNAME="rhel9-rootfs"

WORKDIR="${CI_PROJECT_DIR:-$(pwd)}"
ROOTFS="${WORKDIR}/build/rhel9-rootfs"
OUTPUT_DIR="${ROOTFS_OUTPUT_DIR:-/home/gitlab-runner/rootfs-output}"
OUTPUT="${OUTPUT_DIR}/rhel9-rootfs.tar"
RUNNER_USER="${SUDO_USER:-gitlab-runner}"
RUNNER_GROUP="$(id -gn "$RUNNER_USER")"

echo "Preparing RHEL 9 root filesystem..."
echo "Root filesystem: $ROOTFS"
echo "Persistent output: $OUTPUT"
echo "Container hostname: $CONTAINER_HOSTNAME"

install -d -o "$RUNNER_USER" -g "$RUNNER_GROUP" -m 0750 "$OUTPUT_DIR"
mkdir -p "$WORKDIR/build"

TEMP_OUTPUT="$(mktemp "$OUTPUT_DIR/.rhel9-rootfs.tar.XXXXXX")"

cleanup() {
    if [[ -n "${TEMP_OUTPUT:-}" ]]; then
        rm -f -- "$TEMP_OUTPUT"
    fi
    if [[ -d "$ROOTFS" ]]; then
        chmod -R u+rwX "$ROOTFS" || true
        chown -R "$RUNNER_USER:$RUNNER_GROUP" "$ROOTFS" || true
    fi
    if [[ -d "$WORKDIR/build" ]]; then
        chown "$RUNNER_USER:$RUNNER_GROUP" "$WORKDIR/build" || true
    fi
}
trap cleanup EXIT

rm -rf "$ROOTFS"
mkdir -p "$ROOTFS"

# Install packages inside rootfs
dnf --installroot="$ROOTFS" \
    --releasever=9 \
    --setopt=install_weak_deps=False \
    --setopt=tsflags=nodocs \
    install -y \
    bash \
    coreutils \
    glibc \
    dnf \
    procps-ng \
    shadow-utils \
    passwd \
    findutils \
    grep \
    sed \
    tar \
    gzip \
    which \
    vim-minimal \
    less \
    util-linux \
    iproute \
    iputils \
    bind-utils \
    curl \
    wget \
    net-tools \
    openssh-clients \
    traceroute \
    nmap-ncat \
    hostname \
    sudo \
    lsof \
    strace \
    tcpdump \
    psmisc \
    file \
    gcc \
    make \
    git \
    python3 \
    python3-pip \
    perl \
    unzip \
    jq

dnf --installroot="$ROOTFS" --releasever=9 clean all

echo "Copying DNF repository definitions and signing keys..."
mkdir -p "$ROOTFS/etc/yum.repos.d" "$ROOTFS/etc/pki/rpm-gpg"

if compgen -G "/etc/yum.repos.d/*.repo" > /dev/null; then
    cp -a /etc/yum.repos.d/*.repo "$ROOTFS/etc/yum.repos.d/"
else
    echo "WARNING: No .repo files found in /etc/yum.repos.d"
fi

if [[ -d /etc/pki/rpm-gpg ]]; then
    cp -a /etc/pki/rpm-gpg/. "$ROOTFS/etc/pki/rpm-gpg/"
fi

echo "Configuring container hostname..."

# Create hostname file
echo "$CONTAINER_HOSTNAME" > "$ROOTFS/etc/hostname"

echo "Configuring Bash prompt..."

# Configure root user's Bash prompt
cat > "$ROOTFS/root/.bashrc" <<'EOF'
# Custom RHEL 9 container prompt
export PS1='\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]# '
EOF

# Configure default prompt for login shells of other users
mkdir -p "$ROOTFS/etc/profile.d"

cat > "$ROOTFS/etc/profile.d/custom-prompt.sh" <<'EOF'
# Custom RHEL 9 container prompt
if [ -n "$BASH_VERSION" ]; then
    export PS1='\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]# '
fi
EOF

chmod 644 "$ROOTFS/etc/hostname"
chmod 644 "$ROOTFS/root/.bashrc"
chmod 644 "$ROOTFS/etc/profile.d/custom-prompt.sh"

echo "Verifying root filesystem..."

if [[ ! -x "$ROOTFS/usr/bin/bash" ]]; then
    echo "ERROR: Bash installation failed in rootfs"
    exit 1
fi

if [[ ! -f "$ROOTFS/etc/hostname" ]]; then
    echo "ERROR: Hostname configuration missing"
    exit 1
fi

if [[ ! -f "$ROOTFS/root/.bashrc" ]]; then
    echo "ERROR: Bash configuration missing"
    exit 1
fi

echo "Hostname:"
cat "$ROOTFS/etc/hostname"

echo "Bash prompt configuration:"
cat "$ROOTFS/root/.bashrc"

echo "RHEL 9 root filesystem created successfully!"
echo "Location: $ROOTFS"

echo "Packaging root filesystem..."
echo "Temporary output: $TEMP_OUTPUT"

tar --numeric-owner -C "$ROOTFS" -cpf "$TEMP_OUTPUT" .
chown "$RUNNER_USER:$RUNNER_GROUP" "$TEMP_OUTPUT"
chmod 0640 "$TEMP_OUTPUT"

# Replace the previous archive only after the new archive is complete.
mv -f -- "$TEMP_OUTPUT" "$OUTPUT"
TEMP_OUTPUT=""

echo "Root filesystem packaged successfully!"
ls -lh "$OUTPUT"

echo "Persistent rootfs location: $OUTPUT"
