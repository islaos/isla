# Distro

Packaging and installer for distributions other than NixOS: Arch Linux.

The Nix modules in `modules/` are the reference, and each folder here repeats their work for its package manager. A change to a unit, a command or a desktop entry there needs the same change here.

<!-- pages:start -->

## Modules

- [`arch/`](arch/README.md): The Arch Linux packages of Isla and the scripts that install them and wire them into Hyprland.

<!-- pages:end -->
