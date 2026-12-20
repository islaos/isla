# Isla on Arch Linux

Isla ships as two pacman packages built from this checkout with makepkg:

- `isla-quickshell`: Quickshell with the QtWebEngine patch
  (`packages/quickshell-webengine/`). It provides and conflicts with
  `quickshell`, so it replaces the stock package.
- `isla`: the shell (`/usr/share/isla/shell`, found as `qs -c isla` through
  `/etc/xdg/quickshell/isla`), the QML modules in `/usr/lib/qt6/qml`, the
  Rust helpers, the wallpaper player, the user units, desktop files, portal,
  `isla-lock` PAM service, icon theme and spell checking dictionaries.

The packages use Arch's own Qt (`qt6-webengine`), not the patched Qt of the
NixOS build (see `../qt.md`), and that is the main difference from it.

## Install

```sh
git clone https://github.com/alysnnix/isla && cd isla
distro/arch/install.sh
```

Run it as your user, not root (it calls `sudo` for pacman). `JOBS=8` caps
the build (default 4), `BUILD_DIR` moves the build (default
`~/.cache/isla-arch`). `--build-only` stops after makepkg, `--no-setup`
skips wiring Hyprland. It builds a clean tree every time, so run it again
to update; the rerun is safe.

The script then runs `isla-setup enable --now`, which:

- adds a marked block to `~/.config/hypr/hyprland.lua` that loads
  `/usr/share/isla/hyprland.lua` (binds, rules, and a `hyprland.start` hook
  that runs `isla-session start`). Arch's Hyprland (0.57) reads only
  `hyprland.lua` and ignores `hyprland.conf`, so with no `hyprland.lua`
  (a fresh install, or a `hyprland.conf` only) it first has Hyprland write
  its default Lua config, then adds the block. Isla's binds are Lua, so a
  Hyprland that still reads only `hyprland.conf` is refused: update it;
- writes `~/.config/hypr/xdph.conf` and
  `~/.config/xdg-desktop-portal/hyprland-portals.conf` (the share picker and
  the file chooser) when they do not exist or carry its tag;
- sets Isla's apps as the default for their links and folders
  (`xdg-mime`) and the icon theme to `Isla`.

`isla-setup status` shows whether it is wired and running; `isla-restart`
restarts the island. The island runs as `quickshell.service` under
`isla-session.target`, started by Hyprland, not by a display manager.

## Uninstall

```sh
distro/arch/install.sh --uninstall
```

Runs `isla-setup disable` (removes the block, the files it owns, the
default apps, and a `hyprland.lua` or `isla-colors.lua` left empty; a
default config Hyprland wrote stays), `pacman -Rns isla isla-quickshell`, and installs the stock
`quickshell` again if it was there before.

## Known gaps

- Optional pieces are optdepends: `networkmanager`, `bluez`, `upower`,
  `power-profiles-daemon` and `udisks2` for their panels,
  `gpu-screen-recorder`, `spotifyd`, `grimblast` and `hunspell-pt-br`
  (the last two are in the AUR). Without a service the panel stays empty.
- The Nix-only parts do not exist here: the NixOS switch card, Focus's root
  half, the Drive backups timer and the Qt patches that pace web views at
  the screen's refresh rate.
- Qt on Arch moves faster than the version the shell is tested against;
  a rebuild after a Qt upgrade is needed for the C++ QML modules.
- Hyprland must be a release that reads `hyprland.lua`.
