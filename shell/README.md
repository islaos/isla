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
- [`control/`](control/README.md): The Control center: quick toggles and the sound, network and Bluetooth pages.
- [`dev/`](dev/README.md): Test hooks, loaded only with `ISLA_DEV=1`.
- [`glances/`](glances/README.md): The glances: the small live views the pill pages through, one folder per kind.
- [`launcher/`](launcher/README.md): The app launcher.
- [`notifications/`](notifications/README.md): The notification service, its banners and history.
- [`overview/`](overview/README.md): The workspace overview, with windows to drag between workspaces.
- [`panel/`](panel/README.md): The panel a click on the pill opens: status, media, tray, glances and apps.
- [`pill/`](pill/README.md): The island window, and the state machine that decides what each monitor's pill shows.
- [`services/`](services/README.md): The singletons that hold shared state and talk to the system.
- [`ui/`](ui/README.md): Widgets shared by every view.
- [`wallpaper/`](wallpaper/README.md): The wallpaper layer (images, shaders and videos) and its picker.

## Small folders

- `appearance/`: `AppearanceGroup.qml`, `AppearancePage.qml`, `ChoiceRow.qml` and 3 more
- `camera/`: `CameraControls.qml`, `CameraNotice.qml`, `CameraPicture.qml` and 9 more
- `capture/`: `CaptureAudio.qml`, `CaptureBar.qml`, `CaptureItems.qml` and 5 more
- `greeter/`: `GreeterCard.qml`, `GreeterChip.qml`, `GreeterFooter.qml` and 8 more
- `guide/`: `GuideCard.qml`, `GuideField.qml`, `GuideFoot.qml` and 6 more
- `ipc/`: `IpcApps.qml`, `IpcShell.qml`, `IpcWork.qml`
- `live/`: `InstallerTheme.qml`, `Live.qml`, `LiveCard.qml` and 3 more
- `lock/`: `Backdrop.qml`, `CardChrome.qml`, `LockCard.qml` and 12 more
- `osd/`: `BrightnessOsdView.qml`, `DemoOsdView.qml`, `LayoutOsdView.qml` and 2 more
- `pairing/`: `CodeField.qml`, `PairingBody.qml`, `PairingButtons.qml` and 7 more
- `plugin/`: `PluginCard.qml`, `PluginCommand.qml`, `PluginContext.qml` and 7 more
- `polkit/`: `IdentityRow.qml`, `PolkitButtons.qml`, `PolkitCard.qml` and 7 more
- `scrim/`: `Scrim.qml`
- `session/`: `CountdownButtons.qml`, `CountdownDial.qml`, `CountdownRing.qml` and 7 more
- `settings/`: `Chip.qml`, `Segmented.qml`, `SegmentedOption.qml` and 10 more
- `share/`: `SharePicker.qml`, `SharePickerView.qml`, `nav.js` and 10 more
- `switcher/`: `Keycap.qml`, `Switcher.qml`, `SwitcherCard.qml` and 11 more
- `wallhaven/`: `SearchField.qml`, `WallhavenFilters.qml`, `WallhavenFooter.qml` and 12 more
- `workshop/`: `WorkshopFoot.qml`, `WorkshopIpc.qml`, `WorkshopLinks.qml` and 8 more

## Files

- `IslaIpc.qml`: The `isla` IPC handler: every command the binds, isla-open, isla-demo and isla-share-picker send to the island.
- `ShellIpcs.qml`: The IPC targets of the small features (power, display, system, theme, wallpaper, notifications, settings, tools, annotate, camera, capture, viewer, ytmusic, wallhaven, workshop, recorder, notes, guide, polkit) the recording's corner marks and the floating camera, grouped for shell.qml, and the language's start.
- `greeter.qml`: Isla's greeter, isla-greeter: the login screen greetd shows at boot, its own Quickshell process on this same config root (so `qs.*` resolves as in the island and the lock), one surface on every screen.
- `lock.qml`: Isla's lock screen, isla-lock: its own Quickshell process on this same config root (so `qs.*` resolves as in the island), the session lock over every screen and, with ISLA_DEV=1, its test hooks.
- `shell.qml`: Isla's entrypoint: the per-monitor islands and their scrims, the helpers' starts, Keep awake's idle inhibitor, night light, the wallpaper layers, the lock screen's facts, the polkit dialog, the overlays (window switcher, workspace overview, Features map), a recording found again and its region's corners, and the IPC handlers (IslaIpc and ShellIpcs' targets), and on the live ISO the welcome and Install button (LiveShell).

<!-- pages:end -->
