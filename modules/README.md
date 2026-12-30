# Modules

The Home Manager and NixOS modules that install Isla, and islaOS built on them.

- `home.nix` is the main one. It runs the shell as the `quickshell` user service and gives it its tools through `PATH` and `ISLA_*` variables, so a new tool or switch the shell needs is added there. It expects Hyprland in the same Home Manager config.
- `modules.isla.enable` turns the whole shell on. `palette`, `wallpaper`, `lock`, `polkit`, `bluetooth.defaultAgent` and `clipboardPersist` default to on, so a host can turn one off.
- `nixos.nix` holds what needs root. Its `ddc`, `recorder`, `browserTabs` and `focus` parts are off by default, `lock` and `cache` are on. Focus needs `modules.isla.focus.enable` and `modules.isla.focus.user`, the user whose island edits it.

What a user can set is in [`docs/configuration.md`](../docs/configuration.md). The Arch copy of this work is [`distro/arch`](../distro/arch/README.md).

<!-- pages:start -->

## Modules

- [`islaos/`](islaos/README.md): islaOS is NixOS, Hyprland and Isla as one system, built as a live install ISO and a QEMU VM.

## Small folders

- `focus/`: Focus's root half: the NixOS options and units, the script and rules that block sites in `/etc/hosts`, and the `focus` command.
- `greeter/`: Isla's login screen: greetd's default_session runs isla-greeter-session, a minimal Hyprland whose only client is shell/greeter.qml (Isla's Quickshell).
- `lock/`: Isla's lock screen and idle behind `modules.isla.lock.enable` (on by default): isla-lock.service (../../shell/lock.qml in a Quickshell process of its own, under ./isla-lock-session.sh, which starts it again if it dies while locked), `isla-lock` (./isla-lock.sh) that starts it, the idle daemon isla-idle (packages/isla-idle: lock on logind's Lock and before sleep, Lock after and Turn off monitors after from Isla's idle.json), the lock's backdrops baked ahead (./lock-bake.sh), Super+L, the island's Lock and Suspend going through isla-lock (ISLA_LOCKER), and Hyprland's misc:allow_session_lock_restore.
- `options/`: The options choosing what Isla runs and how: modules.isla.apps, keybinds, settings and ocr.

## Files

- `browser-tabs.nix`: The Isla Tabs extension (packages/isla-tabs) in Chrome and Chromium, by policy, with the host it talks to.
- `clip-store.sh`: isla-clip-store: what `wl-paste --watch` runs on every clipboard change.
- `clipboard.nix`: The clipboard behind the launcher's clipboard mode: cliphist's watchers as user services (every copy goes through isla-clip-store: 200 items, copies apps mark as passwords skipped, a copy its app clears again soon after dropped, the copy time noted), and wl-clip-persist behind `modules.isla.clipboardPersist`, on by default.
- `desktop.nix`: Isla's apps for the rest of the desktop: their desktop entries, the link and file types they take, and Isla Files as folder handler and file chooser.
- `drive.nix`: Isla Files' Google Drive backups (docs/drive/README.md): every 15 minutes `isla-files drive due` starts the backups whose daily time passed, whose upload limit wait ended or that wait for the internet, so nothing hangs on the island being up.
- `home.nix`: Isla under Home Manager: the island shell (Quickshell QML in ../shell) as a user service, the apps it replaces (Spotify, Slack, WhatsApp) and their links, Isla Files as the file manager and file picker, the Isla icon theme, and its Hyprland binds (./hyprland.lua).
- `hyprland.lua`: Isla's Hyprland binds, window rules and layer rules, appended by modules/home.nix.
- `nixos.nix`: Isla's system half: the Chrome policy behind the island's app links, i2c access for monitor brightness over DDC/CI, the lock screen's PAM service, the screen recorder's capture, the binary cache, and Focus (modules/focus).
- `share-picker.sh`: isla-share-picker: xdg-desktop-portal-hyprland's screen share picker, the island's own (pickShare) or hyprland-share-picker.
- `shot-fallback.sh`: The screenshot keys while the island is down: `arm` binds them to grimblast here, `disarm` gives them back to Capture's events, and `area`, `output` or `active` take the shot (copied, and saved to Pictures/Screenshots).

<!-- pages:end -->
