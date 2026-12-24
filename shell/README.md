# Shell

The Quickshell (QML) configuration that draws the whole desktop shell.

`shell.qml` creates one island per monitor. Everything the island can show is an `Activity`, and the one with the highest priority is on screen. Views read the singletons in `services/` and call them; a service should not depend on a view. The lock screen and the login screen are separate processes with their own entry files.

Every folder here is a QML module, `import qs.<path>`, so its name is one lowercase word. Files in one folder see each other without an import.

- How the pieces fit: [`docs/architecture.md`](../docs/architecture.md)
- Trying a change: [`docs/sandbox.md`](../docs/sandbox.md), never on the live session

<!-- pages:start -->

## Modules

- [`annotate/`](annotate/README.md): Drawing over the screen, and the layer the screen capture runs on.
- [`apps/`](apps/README.md): The full apps that open inside the island, one folder each.
- [`control/`](control/README.md): The Control center: quick toggles and the pages for sound, network, Bluetooth, display and power.
- [`dev/`](dev/README.md): Test hooks, loaded only with `ISLA_DEV=1`.
- [`glances/`](glances/README.md): The glances: the small live views the pill pages through, one folder per kind.
- [`launcher/`](launcher/README.md): The app launcher, with calculator, emoji and clipboard modes.
- [`notifications/`](notifications/README.md): The notification service, its banners and history.
- [`overview/`](overview/README.md): The workspace overview, with windows to drag between workspaces.
- [`panel/`](panel/README.md): The panel that a click on Home or Super+I opens: status, media, glances, apps, tray and notifications.
- [`pill/`](pill/README.md): The island window, and the state machine that decides what each monitor's pill shows.
- [`services/`](services/README.md): The singletons that hold shared state and talk to the system.
- [`ui/`](ui/README.md): Widgets shared by every view.
- [`wallpaper/`](wallpaper/README.md): The wallpaper layer (images, shaders and videos) and its picker.

## Small folders

- `appearance/`: The Appearance page: theme, colours and what is recoloured.
- `camera/`: The floating camera, a window of its own.
- `capture/`: What the island shows while capturing the screen: the bar, the countdown and the recording's corner marks.
- `greeter/`: The login screen that `greeter.qml` runs.
- `guide/`: The Features map, a searchable window of everything Isla does.
- `ipc/`: The parts of the `isla` IPC handler, grouped by subject.
- `live/`: The welcome card and Install button of the islaOS live image.
- `lock/`: The lock screen that `lock.qml` runs.
- `osd/`: The short displays for volume, microphone, brightness and keyboard layout.
- `pairing/`: The Bluetooth pairing card.
- `plugin/`: The types a plugin builds on, the public `qs.plugin` API.
- `polkit/`: The password dialog for administrator requests.
- `scrim/`: The dimmed layer behind cards and overlays that open outside the island.
- `session/`: The countdown before a restart or shutdown, and what is still unsaved.
- `settings/`: The island's own settings and the rows and switches they share.
- `share/`: The picker that asks which screen or window to share.
- `switcher/`: The window switcher.
- `wallhaven/`: The Wallhaven page: searching and picking wallpapers.
- `workshop/`: The Steam Workshop page: searching Wallpaper Engine's videos.

## Files

- `IslaIpc.qml`: The `isla` IPC handler: every command the binds, isla-open, isla-demo and isla-share-picker send to the island.
- `ShellIpcs.qml`: The IPC targets of the small features (power, display, system, theme, wallpaper, notifications, settings, tools, annotate, camera, capture, viewer, ytmusic, wallhaven, workshop, recorder, notes, guide, polkit) the recording's corner marks and the floating camera, grouped for shell.qml, and the language's start.
- `greeter.qml`: Isla's greeter, isla-greeter: the login screen greetd shows at boot, its own Quickshell process on this same config root (so `qs.*` resolves as in the island and the lock), one surface on every screen.
- `lock.qml`: Isla's lock screen, isla-lock: its own Quickshell process on this same config root (so `qs.*` resolves as in the island), the session lock over every screen and, with ISLA_DEV=1, its test hooks.
- `shell.qml`: Isla's entrypoint: the per-monitor islands and their scrims, the helpers' starts, Keep awake's idle inhibitor, night light, the wallpaper layers, the lock screen's facts, the polkit dialog, the overlays (window switcher, workspace overview, Features map), a recording found again and its region's corners, and the IPC handlers (IslaIpc and ShellIpcs' targets), and on the live ISO the welcome and Install button (LiveShell).

<!-- pages:end -->
