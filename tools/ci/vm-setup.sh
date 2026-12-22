#!/usr/bin/env bash
# Prepares a throwaway CI runner VM for isla-sandbox: user namespaces, a virtual DRM card (vkms) and Mesa where NixOS keeps its GL drivers.
#
# Usage: vm-setup.sh MESA_STORE_PATH   (needs sudo; never run it on a desktop)
set -euo pipefail

[ -n "${CI:-}" ] || { echo "vm-setup.sh only runs in CI" >&2; exit 1; }
sudo sysctl -w kernel.apparmor_restrict_unprivileged_userns=0
sudo apt-get update -qq
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "linux-modules-extra-$(uname -r)"
sudo modprobe vkms
sudo udevadm settle
sudo chmod a+rw /dev/dri/*
sudo ln -sfn "$1" /run/opengl-driver
