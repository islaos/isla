# Isla on Arch Linux

The Arch Linux packages of Isla and the scripts that install them and wire them into Hyprland.

`install.sh` runs `makepkg` on `PKGBUILD`, which builds two packages: `isla-quickshell` (Quickshell patched for QtWebEngine, on Arch's own Qt) and `isla`. `package-files.sh` lays out everything that is not compiled. `isla-setup` then edits only what it marks as its own in the user's config, so `disable` can undo it.

- Installing, updating and the known gaps: [`docs/distro/arch.md`](../../docs/distro/arch.md)
- What these files repeat: [`modules`](../../modules/README.md)

<!-- pages:start -->

## Small folders

- `bin/`: The commands the packages install, such as `isla-open` and `isla-restart`, several of them copies of ones `modules/` writes with Nix.
- `desktop/`: Desktop entries of Isla's apps and of the link handler for the browser.
- `units/`: The systemd user units and the session target that starts them.

## Files

- `hyprland-arch.lua`: The Arch side of Isla's Hyprland config, appended to modules/hyprland.lua by package-files.sh.
- `install.sh`: install.sh: builds and installs Isla on Arch Linux from this checkout (pacman packages through makepkg), wires it into the user's Hyprland, or removes it again; idempotent.
- `isla-setup`: isla-setup: wires the installed Isla into one user's Hyprland session (enable), takes it out again (disable) or reports it (status); idempotent, touches only what it marks as its own.
- `package-files.sh`: package-files: the rest of the isla package that is not compiled: scripts, units, Hyprland snippet, desktop, D-Bus and portal files, PAM service, icons and dictionaries; PKGBUILD's package_isla runs it.

<!-- pages:end -->
