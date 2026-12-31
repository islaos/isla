# Packages

The programs and native modules the shell needs besides QML, each built on its own by Nix.

The shell's Rust helpers (`isla-files`, `isla-calendar`, `isla-mail` and `isla-system`) exchange JSON lines with it over stdio, each described in its `PROTOCOL.md`. `isla-idle` is a daemon of its own, `isla-wallpaper-player` a sandboxed C++ decoder, and `isla-plugin` and `isla-launch` are commands. `isla-native` and `isla-motion` are C++ QML modules, for what runs every frame. The rest are patched dependencies and the packaged web pages.

<!-- pages:start -->

## Modules

- [`isla-calendar/`](isla-calendar/README.md): The Rust process behind the calendar: accounts, Google Calendar, sync and cache.
- [`isla-files/`](isla-files/README.md): The Rust process behind Isla Files: everything that touches the file system, devices or the network.
- [`isla-idle/`](isla-idle/README.md): The Rust daemon that locks the session and turns the monitors off when idle.
- [`isla-launch/`](isla-launch/README.md): The command that launches apps from the island.
- [`isla-mail/`](isla-mail/README.md): The Rust process behind Mail: Gmail over IMAP and SMTP, and the notification rules.
- [`isla-motion/`](isla-motion/README.md): The C++ spring that moves the shell's animations.
- [`isla-native/`](isla-native/README.md): The C++ QML modules for what runs every frame, one folder each.
- [`isla-plugin/`](isla-plugin/README.md): The command that installs and manages plugins.
- [`isla-system/`](isla-system/README.md): The Rust process for system services: Bluetooth pairing, polkit, sampling, Tailscale, Logitech devices and more.
- [`isla-tabs/`](isla-tabs/README.md): The browser extension that tells the island which tabs play, and the host that connects the two.
- [`isla-wallpaper-player/`](isla-wallpaper-player/README.md): The sandboxed C++ decoder for pictures and videos.

## Small folders

- `isla-site/`: isla-site: the landing page as deployed, bundled by site/build.sh.
- `isla-storybook/`: isla-storybook: Isla's component reference (storybook/), built to static files.
- `qtwebengine-vsync/`: Isla's Qt 6: nixpkgs-isla's scope with QtWebEngine patched so web views run at the screen's refresh rate instead of 60 fps, and survive a move to another window on the threaded render loop, and Qt Quick patched so an empty Text does not keep its ancestors walking their subtree on every move (each patch's header, docs/qt.md).
- `quickshell-webengine/`: Quickshell with QtWebEngine, for the island's WhatsApp view (shell/apps/whatsapp).
- `web-dictionaries/`: Spell checking dictionaries for the island's web views (Slack, WhatsApp): Hunspell's Brazilian Portuguese and US English, converted to Chromium's .bdic format by the qtwebengine the island runs on.

<!-- pages:end -->
