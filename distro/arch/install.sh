#!/usr/bin/env bash
# install.sh: builds and installs Isla on Arch Linux from this checkout (pacman packages through makepkg), wires it into the user's Hyprland, or removes it again; idempotent.
# Usage: distro/arch/install.sh [--no-setup] [--build-only] | --uninstall
# JOBS caps the build (default 4); BUILD_DIR is where makepkg works (default ~/.cache/isla-arch).
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../.." && pwd)
build=${BUILD_DIR:-$HOME/.cache/isla-arch}
state=${XDG_STATE_HOME:-$HOME/.local/state}/isla-arch
mode=install setup=1
for arg in "$@"; do
  case $arg in
    --uninstall) mode=uninstall ;;
    --no-setup) setup=0 ;;
    --build-only) mode=build ;;
    *)
      echo "usage: install.sh [--no-setup] [--build-only] | --uninstall" >&2
      exit 2
      ;;
  esac
done

[ "$(id -u)" -ne 0 ] || { echo "install.sh: run it as your user, it asks for sudo itself" >&2; exit 1; }
command -v pacman >/dev/null || { echo "install.sh: this is for Arch Linux (pacman not found)" >&2; exit 1; }

uninstall() {
  isla-setup disable || true
  sudo pacman -Rns --noconfirm isla isla-quickshell
  if [ -f "$state/had-quickshell" ]; then
    sudo pacman -S --needed --noconfirm quickshell
    rm -f "$state/had-quickshell"
  fi
  echo "Isla removed. Log out of Hyprland to stop what is still running."
}

build_packages() {
  sudo pacman -S --needed --noconfirm base-devel git
  mkdir -p "$build"
  tar -C "$root" --exclude=target --exclude=node_modules -czf "$build/isla-src.tar.gz" \
    --transform 's|^|isla/|' LICENSE shell modules packages icons distro
  cp "$here/PKGBUILD" "$here/isla.install" "$build/"
  (cd "$build" && MAKEFLAGS="-j${JOBS:-4}" makepkg -sfC --noconfirm)
}

install_packages() {
  mkdir -p "$state"
  if pacman -Qq quickshell >/dev/null 2>&1 && ! pacman -Qq isla-quickshell >/dev/null 2>&1; then
    touch "$state/had-quickshell"
  fi
  # --ask 4 lets pacman replace the stock quickshell, which isla-quickshell conflicts with.
  sudo pacman -U --noconfirm --ask 4 "$build"/isla-quickshell-*.pkg.tar.zst "$build"/isla-0*.pkg.tar.zst
}

case $mode in
  uninstall) uninstall ;;
  build) build_packages ;;
  install)
    build_packages
    install_packages
    if [ "$setup" -eq 1 ]; then isla-setup enable --now; fi
    ;;
esac
