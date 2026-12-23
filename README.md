# Create a RHEL 9 Container Image

Automated RHEL 9 root filesystem generation and custom Podman container image creation using shell scripts and GitHub Actions.

The project uses a self-hosted RHEL 9 runner to validate prerequisites, install required packages, generate a minimal RHEL 9 root filesystem, package it as a TAR archive, and build a custom container image.

Container images are tagged using the first 7 characters of the Git commit SHA for version tracking

## Requirements

- RHEL-compatible Linux host with DNF and access to RHEL 9 packages.
- Root access (`sudo`).
- Podman and Buildah to build the image.

## Build

Run these commands from the project directory:

```bash
sudo bash scripts/01-prerequest.sh
sudo bash scripts/02-create-rootfs.sh
sudo bash scripts/03-build-container.sh
```

1. `01-prerequest.sh` installs and checks Podman and Buildah.
2. `02-create-rootfs.sh` installs the listed RPMs into `build/rhel9-rootfs`
   and creates the rootfs archive.
3. `03-build-container.sh` builds the image from the archive with `FROM scratch`.
   The image is stored locally and is not pushed to a registry.

Edit the package list in `scripts/02-create-rootfs.sh` to add or remove packages
for your workload. The archive is saved to
`/home/gitlab-runner/rootfs-output/rhel9-rootfs.tar` by default. Set
`ROOTFS_OUTPUT_DIR` to change this location.

## Optional: Use a DVD ISO

Mount the RHEL DVD ISO and configure its BaseOS and AppStream folders as DNF
repositories. Set `priority=1` in each repository file to prefer the ISO when
the same package is available elsewhere. To guarantee an offline build, disable
other repositories in the `dnf install` command in
`scripts/02-create-rootfs.sh`. The ISO must contain the requested packages and
their dependencies.

## Optional: Use chroot

To enter the rootfs without building a Podman image, run:

```bash
sudo chroot build/rhel9-rootfs /bin/bash
```

Type `exit` to leave. A basic shell does not need bind mounts. `chroot` shares
the host kernel and is not a security boundary.

## GitHub Actions

The pipeline can be started from the GitHub Actions Workflow. It uses a Shell runner tagged
self-hosted, Linux and X64 and builds the rootfs and image in sequence.
