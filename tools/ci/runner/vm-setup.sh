#!/usr/bin/env bash
# Prepares a throwaway CI runner VM for isla-sandbox: user namespaces, a virtual DRM card (vkms) and Mesa where NixOS keeps its GL drivers.
#
# Usage: vm-setup.sh MESA_STORE_PATH   (needs sudo; never run it on a desktop)
set -euo pipefail

[ -n "${CI:-}" ] || {
  echo "vm-setup.sh only runs in CI" >&2
  exit 1
}
sudo sysctl -w kernel.apparmor_restrict_unprivileged_userns=0
# GitHub's kernels ship vkms; the generic Ubuntu one of VMX keeps it in an extra package.
if ! modinfo vkms >/dev/null 2>&1; then
  # A VMX boot sometimes leaves /boot unmounted, and depmod needs the System.map in it.
  mountpoint -q /boot || sudo mount /boot
  sudo apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "linux-modules-extra-$(uname -r)"
fi
sudo modprobe vkms
sudo udevadm settle
sudo chmod a+rw /dev/dri/*
sudo ln -sfn "$1" /run/opengl-driver

# vkms reports its virtual connector as connected, so isla-sandbox's own pick
# (a card with no monitor) passes over it: name it.
for card in /sys/class/drm/card[0-9]*; do
  if [[ $(readlink -f "$card") == */vkms/* && ${card##*/} =~ ^card[0-9]+$ ]]; then
    echo "ISLA_SANDBOX_DRM_DEVICE=/dev/dri/${card##*/}" | tee -a "$GITHUB_ENV"
    exit 0
  fi
done
echo "no vkms card among: $(readlink -f /sys/class/drm/card* | tr '\n' ' ')" >&2
exit 1
