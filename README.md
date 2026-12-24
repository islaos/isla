<div align="center">

<a href="https://islaos.org">
  <img src="site/art/logo-wordmark.svg" alt="islaOS" width="420" />
</a>

### A Dynamic Island style shell for Hyprland, and the NixOS system built around it

[![Status](https://img.shields.io/badge/status-road%20to%201.0-38BDF8?style=flat-square)](https://github.com/islaos/isla/milestones)
[![Platform](https://img.shields.io/badge/platform-NixOS%20%7C%20Hyprland-181818?style=flat-square)](docs/islaos/islaos.md)
[![License](https://img.shields.io/github/license/islaos/isla?style=flat-square&color=4ADE80)](LICENSE)
[![Docs](https://img.shields.io/badge/docs-islaos.org-000000?style=flat-square)](https://islaos.org/docs/)

[Website](https://islaos.org) · [Docs](https://islaos.org/docs/) · [Contributing](.github/CONTRIBUTING.md) · [Sponsor](https://github.com/sponsors/alysnnix)

<img src="site/art/og-1200x630.png" alt="The Isla island over a Hyprland desktop" width="840" />

</div>

---

Isla is one pill at the top center of the screen that is the whole shell:
the bar, the app launcher, notifications, media, calendar, the Control center
and a file manager, written in [Quickshell](https://quickshell.org) QML on
[Hyprland](https://hyprland.org). **islaOS** is NixOS, Hyprland and Isla as
one installable system.

- **One island:** glances (media, calendar, timer, weather, system, VPN) live
  in the pill and open into cards with a spring
- **Launcher** with apps, a calculator and unit converter (`=`), emoji (`:`)
  and the clipboard history (`>`)
- **Control center:** sound, network, Bluetooth, display (brightness over
  DDC/CI, night light), power modes and quick toggles
- **Capture and Annotate:** screenshots, screen recording, OCR and a color
  picker, with drawing on top
- **Isla Files**, a file manager with a Rust core, and web apps (Spotify,
  WhatsApp, Slack, Discord, Telegram) restyled to match
- **Window switcher** (Alt+Tab) with live thumbnails, and an overview

## Install

### islaOS (ISO)

A live and install image for x86_64 machines, UEFI or legacy BIOS. Download it
from [GitHub Releases](https://github.com/islaos/isla/releases); `INSTALL.txt`
there has the steps. The project is at 0.9.0, not yet 1.0: expect rough edges
and keep a backup of your files. To build the image yourself, see
[`docs/islaos/islaos.md`](docs/islaos/islaos.md).

### Home Manager module (existing NixOS with Hyprland)

```nix
# flake.nix
{
  inputs.isla.url = "github:islaos/isla";
}

# home.nix
{ inputs, ... }:
{
  imports = [ inputs.isla.homeManagerModules.default ];
  modules.isla.enable = true;
}

# configuration.nix (Isla's binary cache, the lock screen's password check)
{ inputs, ... }:
{
  imports = [ inputs.isla.nixosModules.default ];
  modules.isla.enable = true;
}
```

Isla's patched Qt comes built from `cache.islaos.org`, which the NixOS module
adds to your system. Your first switch does not have it yet, so pass it once,
or Nix compiles QtWebEngine for hours (see [`docs/qt.md`](docs/qt.md)):

```bash
sudo nixos-rebuild switch --flake .#HOST \
  --option extra-substituters https://cache.islaos.org \
  --option extra-trusted-public-keys isla-cache-1:x8tKEMJ+tyYguvO1cp0aGk8xVKeakbuJvTBXegSnqz0=
```

An Arch Linux package recipe lives in [`distro/arch/`](distro/arch).

## Keys

|Keys|What|
|---|---|
|Super+I|the panel, Isla's hub|
|Super+C|the Control center|
|Super+E|Isla Files|
|Print, Super+Shift+S|Capture: drag a region or click for the whole screen|
|Shift+Print, Alt+Print|a shot of the monitor or of the window|
|Alt+Tab|the window switcher|
|Ctrl+Alt+Backspace|restart the island if it ever freezes ([`docs/freeze.md`](docs/freeze.md))|

## Development

Read [`CONTRIBUTING.md`](.github/CONTRIBUTING.md) and the
[docs index](docs/README.md), then [`INDEX.md`](INDEX.md) for the map of every
source file. Everything is tested in `isla-sandbox`, a
headless Hyprland harness ([`docs/sandbox.md`](docs/sandbox.md)):

```bash
nix run .#isla-sandbox -- start ./shell
nix run .#quality
```

## Sponsor

Isla is built and maintained by one person. If it is useful to you, consider
[sponsoring the work](https://github.com/sponsors/alysnnix).

## License

[MIT](LICENSE). The patches to third-party code under `packages/`
(Quickshell, QtWebEngine and Qt Quick) are under those projects' license,
LGPL-3.0. App names and logos in `icons/` are trademarks of their owners,
used only to identify the apps.
