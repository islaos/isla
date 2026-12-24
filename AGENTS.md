# Isla

A Dynamic Island style shell for Hyprland, written in Quickshell QML: one pill
at the top center that is the bar, the app launcher, notifications, Spotify,
YouTube Music, WhatsApp, Slack, Discord, Telegram and a file manager (Isla Files). An open source (MIT) flake: a Home Manager and NixOS module, and islaOS,
the installable image built on it.

Read `INDEX.md` first: the map of every source file, one line each.

## Layout

|Path|What|
|---|---|
|`shell/`|the Quickshell config; `shell.qml` is the entrypoint, `lock.qml` the lock screen's (`isla-lock`, its own process on the same config root)|
|`shell/pill/`|the island window and the Activity priority machinery; `deck/` is each monitor's state machine (carousel, open view, idle return, bubbles, temporary glances, menu, edit), `glances/` the pager with its input and dots, `bubbles/`, `menu/` and `edit/` what hangs around the pill|
|`shell/glances/`|the glances, one folder per kind (`home`, `calendar`, `timer`, `media`, `lyrics`, `weather`, `vpn`, `tailscale`, `focus`, `system`, `nixos`, `recorder`, `notes`, `notification`, `peek`, `pending`, `call`, `meeting`, `tools`), each a GlanceDef with its row, bubble mini, card and quick actions; the pill's carousel shows Home, live and temporary glances, Pending and the ones put in the pill (`glancePill`), the panel's hub all of them; `kit/` the base types, `parts/` shared card parts, `Glances.qml` the registry|
|`shell/panel/`|the panel a click on Home or Super+I opens (ExpandedView), Isla's hub: header, status, media card, tray and tray menu; `hub/` its live strip, glance tiles, app grid, tools and keyboard navigation|
|`shell/settings/`|the island's own settings (Island settings, a section of the Settings app): `body/` their groups (IslandSettingsBody), which the app's Island settings page hosts, and the rows, switches and segmented controls they share|
|`shell/control/`|the Control center screen (Super+C, ControlView): the front (FrontPage) and its pages on a page stack, each page in its own folder; `inuse/` the front's "In use" group (microphone, camera and screen share rows); `tiles/` the tile and its definition, and one file per quick toggle tile, listed in ControlTiles; `parts/` its rows, groups, sliders, buttons and toast; `states/` the shared loading bar and error line; `sound/` the Sound page with its device groups, app streams and level meter; `network/` the Network page with its groups, network rows, password form and details; `bluetooth/` the Bluetooth page with its adapter group, device rows, battery mark and Other devices|
|`shell/osd/`, `shell/launcher/`, `shell/notifications/`|the volume, microphone and layout OSDs, the app launcher, notifications (service, banner, history)|
|`shell/camera/`|the floating camera (Super+Alt+C, `isla-camera`): a window of its own that Hyprland floats, pins, moves and resizes (the rule on its title in `modules/hyprland.lua`), only there while open; its picture, pointer, controls and placer, and `source/`, the capture loaded by URL (QtMultimedia, or a clip in the sandbox); its services are `shell/services/camera/` (the settings and pure rules, the cameras plugged in), its settings the Settings app's Camera page|
|`shell/share/`|the screen share picker the portal asks through `isla-share-picker` (SharePicker request state, SharePickerView and its parts)|
|`shell/lock/`|the lock screen `lock.qml` runs: the session lock and its unlock (LockSession), one surface per screen with the blurred wallpaper (Backdrop) and the card hanging from the top (LockCard); `form/` the clock, media, password form and footer, `countdown/` Restart and Shut down asking first; its services are `shell/services/lock/` (PAM, logind's locked hint, power calls, keyboard, media, wallpaper, the island's facts)|
|`shell/pairing/`|the Bluetooth pairing card isla-system's agent asks for (PairingView, priority 110, over anything open), its head, code, code field, buttons, the scrim window and its words by request kind|
|`shell/polkit/`|the polkit dialog isla-system's agent asks for, outside the island: an overlay window per monitor over the scrim (PolkitWindow), the card, its head, Details, user choice, password field and buttons, and the `isla-polkit` IPC target|
|`shell/annotate/`|Annotate (Super+Shift+D, `isla-annotate`) and the layer Capture runs on: AnnotateView, the bar the pill becomes for each stage (`toolbar/`: the drawing toolbar and Crop's bar), AnnotateOverlay, the layer over the monitor, and `ink/`, the only files that import `Isla.Ink`, loaded by URL (the strokes, Pixelate's blocks, Freeze's screen copy, the selection for Capture and Crop, the Text field, the PNG output)|
|`shell/capture/`|Capture's views (Print, Super+Shift+S, `isla-capture`): its bar, countdown and pick lists, and the corners around a region being recorded|
|`shell/overview/`|the workspace overview (Super+grave, `isla-overview`): its state, overlay window, keys, card and head; `grid/` the monitor sections, workspace cells, window tiles with their snapshots and capture turns, and the drag ghost|
|`shell/guide/`|the Features map (Super+/, `isla-guide`): its overlay window, card, head, search field, rows, foot and layout (`map.js`); its state, the registry every view reads (`features.js`: each feature's name, line, glyph, keys, IPC calls and date) and what each row runs (`FeatureActions`) are `shell/services/guide/`, which the Settings app's Features section and the launcher's system results read too|
|`shell/ui/`|shared widgets (Glyph, CircleButton, Reveal, Spring, ...)|
|`shell/wallpaper/`|Isla's wallpaper (`modules.isla.wallpaper.enable`): the layer on each output's background (two slots, each an image, a shader or a video, and the shader's poster), the Wallpaper and theme page with its picker and Playback group, and `isla-wallpaper`; `picker/` the picker's grid, its local search and the Workshop source's states and greyed tiles; `shader/` loads `Isla.Wallpaper` by URL (`packages/isla-native/wallpaper/`: `PosterWriter`, the built-in shaders as `.qsb`; their clock is `Isla.Wave`'s `ShaderClock` on `WindowClock`) and holds the picker's shader tiles; `video/` loads its video items by URL (`VideoWallpaper`, `VideoPreview`, `VideoCheck`, which run `isla-wallpaper-player` in bubblewrap and import its dmabufs) and holds the picker's video tiles; its services are `shell/services/wallpaper/` (the picks, `WallpaperActivity`'s pause reasons, the shader catalogue, the videos' settings); `shell/workshop/` is the Steam Workshop page (Wallpaper Engine's videos, searched with the user's Steam Web API key, Get in Steam), its services `shell/services/workshop/` (the search, and `WorkshopSource`, the subscribed items from Steam's libraries)|
|`shell/services/`|cross-cutting singletons: `state/` (IslaState, Theme, SettingsApp), `system/` (clock, media, OSD, status, weather, windows), `focus/` (Focus: root's status.json, the user's config.json, the Unlock wait, and closing a blocked app's windows), `desktop/` (app icons and index), `island/` (Decks, Pending, TimerService, ControlCenter), `modal/` (whether a pairing card, the session countdown or a polkit request is up, which keyboard-grabbing overlays yield to), `attention/` (the windows asking for attention, from Hyprland's urgent event), `audio/` (PipeWire's outputs, inputs and app streams for the Sound page), `network/` (NetworkManager's devices, security and signal words, and the details query for the Network page), `bluetooth/` (Pairing: the agent's requests and the island's pairings; Scan and Discoverable, held by the Control center; the device words and names.js, a device name made safe to show), `calendar/` (the calendar provider the glances read), `vpn/` (NordVPN through its CLI), `monitors/` (the Settings app's runtime scale and refresh rate, reverted unless kept), `keyboard/` (the layouts' order, runtime and kept in state.json), `location/` (the city search behind Location, Manual), `tailscale/` (tailscaled through isla-system's LocalAPI client, watched only while a view shows it), `nixos/` (the NixOS switch: its progress from isla-system's switch socket, and the card's Switch, which runs `modules.isla.nixos.switchCommand` in the transient user unit `isla-switch` through `switch.sh` and tails its log), `recorder/` (the screen recorder: gpu-screen-recorder run apart from the island by `record.sh`, found again on start), `notes/` (the Scratchpad's note file, open only while a view shows it), `sampler/` (the System glance's numbers from isla-system's sampler, watched only while a view shows them), `text/` (names.js, a name a device or an app chose made safe to show, its Unicode tables generated by `tools/unicode/`), `privacy/` (what uses the microphone, a camera or the screen, by app: PipeWire's video consumers and isla-system's camera watch, for the pill's in-use dots and the "In use" group), `polkit/` (the polkit agent's request on screen, its prompt and the answers), `annotate/` (the Annotate session, its IPC and the PNG's way to the clipboard and Pictures/Screenshots), `wallhaven/` (Wallhaven's search, results, downloads and API key through isla-system), `core/` (CoreProcess, the stdio helper process, and IslaSystem, the isla-system helper), `demo/` (demo mode and its fake notifications), `tools/` (the screen tools: the color picker through hyprpicker and text from a region through grimblast and tesseract, their IPC `isla-picker` and `isla-ocr`, and the result they show), `capture/` (Capture: its mode, target, delay and options over an Annotate session, the windows to click, the direct shots, its IPC `isla-capture` and the folders it saves to)|
|`shell/dev/`|test hooks loaded only with `ISLA_DEV=1` (`isladev*` IPC targets)|
|`shell/apps/`|one folder per app (`calendar`, `discord`, `files`, `mail`, `settings`, `spotify`, `slack`, `telegram`, `viewer`, `whatsapp`, `ytmusic`): its singleton and view at the root, parts in subfolders; `mail/` is Mail (Super+Shift+M, `docs/mail/`): MailStore and its `store/` parts over `isla-mail`, `notify/` its banners, `view/` the app; `settings/` is the Settings app (Super+Shift+comma): its sidebar, the PageHost that lets it host the Control center's pages without their head and More settings rows, and its own pages (Games, Location, Keyboard, Clipboard and privacy, Island settings, Mail, About); `viewer/` is Isla Viewer (`isla-viewer`, `isla-open viewer`, the pictures' and videos' default), the island grown into a picture or a video with its folder, decoded only by the sandboxed player through `Isla.Viewer`; `ytmusic/` is YouTube Music (Super+Y, `isla-ytmusic`), its page rebuilt in the island's look with no video, played through the engine's own MPRIS player, which Media reads, signed in with youtube.com's cookies only (Google's account sign-in never loads there, `blocksNavigation`); `web/` is the shared base of the web apps (WebApp, WebAppView), and each web app's injected CSS and JS are partials in its `web/css/` and `web/js/`, listed in order in its singleton|
|`icons/`|the "Isla" GTK icon theme and its generator (`generate.py`)|
|`sandbox/`|`isla-sandbox`, a headless Hyprland harness for testing: `isla-sandbox.sh` picks the sandbox and dispatches, `lib/` holds one file per part (start, stop, compositor, input, slow CPU, ...), `namespace/` the user, mount and pid namespace everything runs in (its holder and entry, its private `/run` and `/dev`), `fakes/` the private system bus with its python-dbusmock services (`templates/`, and `polkit/`: polkitd and a fake agent helper), the private PipeWire, the in-use fakes (a recording app, cameras, a screen share), `tailscaled.py`, a fake tailscaled LocalAPI, `wallhaven.py`, a fake Wallhaven API and image host on a Unix socket, `steam/`, a fake Steam Web API and CDN on a Unix socket and a fake Steam library tree with Wallpaper Engine's items, `switch.py` and `switch/`, a recorded NixOS switch to replay, `switch_run.py`, the fake switch command the card's Switch runs, and `fake.py`, the driver of `isla-sandbox fake`|
|`packages/isla-files/`|Rust core of Isla Files (see `DESIGN.md`, `PROTOCOL.md`)|
|`packages/isla-calendar/`|Rust helper of the calendar: GNOME Online Accounts tokens, Google Calendar API, sync, cache, ICS, fake mode (see `PROTOCOL.md`)|
|`packages/isla-mail/`|Rust helper of Mail: GNOME Online Accounts tokens, Gmail over IMAP (XOAUTH2, X-GM-THRID threads, X-GM-RAW searches, IDLE watchers evaluating the notification rules) and SMTP, sanitized HTML, first-page cache, fake mode (see `PROTOCOL.md`)|
|`packages/isla-idle/`|Rust idle daemon (`isla-idle.service`, in place of hypridle): `config.rs` reads `idle.json`, `machine/` is the pure state machine (Lock after, Turn off monitors after, lock before sleep, the idle inhibitors), `login.rs` logind (Lock, LockedHint, PrepareForSleep, the sleep delay inhibitor, systemd's idle inhibitors), `screensaver.rs` the D-Bus `org.freedesktop.ScreenSaver` service, `wayland.rs` ext-idle-notify-v1 and wlr-output-power-management (no hyprctl)|
|`packages/isla-system/`|Rust system helper: the BlueZ pairing agent (`org.bluez.Agent1`), relayed to the island with default deny, the polkit authentication agent (`ISLA_POLKIT=1`; polkit's own helper checks the password), the apps holding a camera open (inotify on `/dev/video*`, `/proc` scanned only on an open or close), the System glance's sampler (`/proc`, hwmon, NVML through `dlopen`), sampling only while watched, tailscaled's LocalAPI (state, peers, exit node; its IPN bus followed only while watched), the NixOS switch socket (`$XDG_RUNTIME_DIR/isla/switch.sock`, nix's internal-json log turned into build counts), Wallhaven (searches, cached thumbnails and downloads through curl, the API key through `secret-tool`), the Steam Workshop (QueryFiles searches and previews through curl, the Steam Web API key through `secret-tool`, and Wallpaper Engine's subscribed items from `libraryfolders.vdf` and each `project.json`), and the Sound page's cards (`pw-dump` run and parsed here, only the cards and the running rate sent back), fake mode (see `PROTOCOL.md`)|
|`packages/isla-wallpaper-player/`|the sandboxed media decoder, C++ on libmpv and a surfaceless EGL context, run in bubblewrap with its own seccomp filter by `Isla.Wallpaper`'s video items and by Isla Viewer's (`Isla.Viewer`: View, a picture decoded once with its size capped, and Watch, a video with its controls and its sound as raw PCM over a pipe): frames out as dmabufs with fences (or a sealed memfd), its protocol in `proto/`, compiled by both sides (see `PROTOCOL.md`); its packet handling's fuzz pass is the flake check `isla-wallpaper-player-fuzz`|
|`packages/quickshell-webengine/`|Quickshell patched for QtWebEngine, with `isla-motion` on its QML import path|
|`packages/isla-motion/`|`Isla.Motion`, Isla's C++ QML module: `NativeSpring`, the engine of `shell/ui/Spring.qml` (see `docs/qt.md`, "The animation driver")|
|`packages/isla-native/`|Isla's C++ QML modules outside Quickshell's build, one directory per module, on the shell's `QML_IMPORT_PATH` (its `default.nix` says why): `graph/` is `Isla.Graph`, the System glance's live graphs (`Sparkline`, a line and area as scene graph geometry from a list of samples), which only `shell/glances/system/graph/LiveGraph.qml` imports, loaded by URL so a missing module costs the graphs alone; `ink/` is `Isla.Ink`, Annotate's drawing (`InkCanvas`, strokes as scene graph geometry rebuilt only on input, texts as text nodes; `InkExport`, the PNG written off the GUI thread; `FrameGate`, a wait for a window's next frames), imported only under `shell/annotate/ink/`; `text/` is `Isla.Text`, the Scratchpad's line height (`LineHeight`, a proportional height on a TextEdit's blocks) and raw text (`DocumentText`, the document without TextEdit's folding of NBSP and U+2028), imported only by `shell/glances/notes/spacing/NoteLineHeight.qml` and `NoteRawText.qml`, likewise loaded by URL; `playback/` is `Isla.Playback`, Spotify's playback clock (`PlaybackClock`: the position interpolated per frame, and the lyrics parsed once per track into arrays and followed; `ProgressEdge`, the edge the position bars anchor to; `LyricFill`, a word's sung part; `BreakDot`, a break's dot, lit and breathing; all moved in C++ with no binding per frame), imported only by `shell/apps/spotify/service/clock/NativeClock.qml`, `shell/apps/spotify/kit/native/Edge.qml` and `shell/apps/spotify/lyrics/native/`, all loaded by URL, without which the position moves only at each poll and the lyrics say they are unavailable; `emoji/` is `Isla.Emoji`, the launcher's emoji search (`EmojiSearch`, emoji-test.txt parsed off the GUI thread, each query ranked on it into `EmojiModel`), imported only by `shell/services/launcher/EmojiNative.qml`, loaded by URL, and its parity and model tests (`tests/`, run only by the flake check `isla-native-emoji` on the emoji-test.txt the shell reads, never in the package's own build); `wave/` is `Isla.Wave` (`WindowClock`, one window's frames as a clock that wakes only that window, never Qt's animation timer; `Cycle`, a looping keyframe track, and `Oscillator`, a sine product, both written straight into a QML property: every long-running loop, the pulses through `shell/ui/wave/WaveLoop.qml`, the Spark and the waveform; `FrameSpring` and `FrameTween`, a spring and a Behavior's tween on the same clock: the overlays' open and close, the scrim's fade, through `WaveSpring.qml` and `WaveTween.qml`), imported only by `shell/ui/wave/NativeOscillator.qml`, `NativeCycle.qml`, `NativeFrameSpring.qml` and `NativeFrameTween.qml`, loaded by URL in `Waves`; its `Cycle` easing test runs only in the flake check `isla-native-wave`; `i18n/` is `Isla.I18n` (`Translator` and the catalogs, `docs/i18n/README.md`), loaded by URL by `shell/services/i18n/`; `probe/` is `Isla.Probe`, dev only (`HandlerProbe`, the pointer handlers an item holds, which QML cannot list), imported only by `shell/dev/input/Probe.qml`, loaded by URL from the hidden views scan; `viewer/` is `Isla.Viewer`, Isla Viewer's media (`ViewImage` and `ViewVideo`, a picture or a video decoded only by the sandboxed `isla-wallpaper-player` in its View and Watch modes, the sound as raw PCM into a `QAudioSink`, nothing else of QtMultimedia; `ViewPort`, zoom and pan on the window's own frames; `ViewMinimap`; `ViewProgress`, the seek bar's position), sharing the wallpaper's video client and `Isla.Wave`'s WindowClock as static libraries with hidden symbols, imported only under `shell/apps/viewer/native/`, loaded by URL (Isla Files' Quick Look uses the same `ViewerKit` items for images and video); its tests run only in the flake check `isla-native-viewer`|
|`packages/qtwebengine-vsync/`|Isla's Qt 6 scope: QtWebEngine patched to pace web views at the screen's refresh rate and to free a moved view's texture on its own render thread, and Qt Quick patched so empty texts stop costing every island move (see `docs/qt.md`)|
|`packages/web-dictionaries/`|the web views' spell checking dictionaries (pt-BR, en-US) as Chromium `.bdic`|
|`packages/isla-site/`|the landing page as deployed: runs `site/build.sh` in a clean build|
|`packages/isla-storybook/`|the Storybook as static files: builds `storybook/` in a clean build, on the shell's theme files|
|`modules/home.nix`|Home Manager module: service, links, portal, icons, binds; imports `clipboard.nix`, `drive.nix` (the `isla-drive-backups` timer: `isla-files drive due` every 15 minutes, `docs/drive/`) and `lock/` (the lock screen and idle behind `modules.isla.lock.enable`: `isla-lock.service` running `isla-lock-session.sh`, the lock's restarting supervisor, `isla-lock.sh`, which starts that unit, `lock-bake.sh`, the backdrops' one-time blur, the idle daemon is `packages/isla-idle`)|
|`modules/hyprland.lua`|Isla's Hyprland binds and rules, appended by the module|
|`modules/share-picker.sh`|`isla-share-picker`, xdg-desktop-portal-hyprland's custom picker: asks the island over IPC (`pickShare`), else hyprland-share-picker|
|`modules/shot-fallback.sh`|`isla-shot-fallback`: the screenshot keys while the island is down (grimblast), armed by `quickshell.service`'s stop and given back by the island once it is up (`Capture.start`)|
|`modules/focus/`|Focus's root half: `focus.nix` (the NixOS options, units and `/etc/hosts` as a copy), `focus-apply.sh` with its rules in `focus-state.jq` (validation, the window, the locked snapshot, the pause), and `focus-cli.sh` (`focus status`, `focus pause`)|
|`modules/nixos.nix`|NixOS module: the Chrome link policy, DDC/CI's i2c, the `isla-lock` PAM service (`modules.isla.lock.enable`), and the recorder's capture (`modules.isla.recorder.enable`)|
|`distro/arch/`|the Arch Linux install (`docs/distro/arch.md`): `install.sh` builds the two pacman packages of its `PKGBUILD` with makepkg (`isla-quickshell`, Quickshell patched for QtWebEngine, and `isla`) and installs them; `package-files.sh` lays out the scripts, units, desktop files, portal, PAM service, icons and dictionaries; `isla-setup` wires the user's Hyprland (marker block in `hyprland.lua`, `xdph.conf`, portal config, default apps) and undoes it; `hyprland-arch.lua`, `units/`, `bin/` and `desktop/` are the Arch counterparts of `modules/`|
|`site/`|the islaOS landing page at islaos.org: split static sources, bundled into `site/dist/` by `site/build.sh` on deploy (with llms.txt's feature list generated from `shell/services/guide/features.js`), deployed by hand with its redirect Worker in `site/redirect/` (see `site/README.md`)|
|`storybook/`|Isla's component reference (React stories on the shell's own theme tokens and a port of its spring, with a scrubbable story clock): the target the QML is held to (see `storybook/README.md`)|
|`docs/areas/README.md`|the repo's areas (core, site, storybook): their paths, packages, CI workflows and what each may read from the core|
|`docs/sandbox.md`|how to test, and how to compare the gestures with their mock (`tools/gestures/`)|
|`tools/gestures/`|the gestures scene driver, mock comparison report and frame traces|
|`docs/distro/arch.md`|installing, updating and removing Isla on Arch Linux, and what is not covered|
|`docs/slack/README.md`|how Slack's restyle is organized (css and js partials, tokens, `ISLA_SLACK_DEV`) and its selector health check|
|`docs/calendar-provider.md`|the calendar provider singleton the calendar implementation fills (fields, live meeting phases, actions)|
|`docs/calendar.md`|Isla's calendar: its pieces, sign in through GNOME Online Accounts (and what the spike showed), fake data, connecting accounts|
|`docs/mail/`|Mail (`README.md`): its pieces, why IMAP and not the Gmail API, the notification rules, the store's contract, fake mode, trying it in the sandbox|
|`docs/wallpaper/`|Isla's wallpaper (`README.md`): moving wallpapers (shaders now; video and Wallpaper Engine later), the state contract, the pause signals and the security model|
|`docs/drive/`|Google Drive in Isla Files (`README.md`): accounts as places, folder backups (Copy or Mirror through rclone, Packed through restic into one repository per account), the nightly timer, the decisions and the backup states|
|`docs/plugins/`|the plugin system (`README.md`: writing and managing a plugin; `design.md`: decisions, trust, versioning, gaps; `protocol.md`: helpers); the public API is `shell/plugin/` (`qs.plugin`), the CLI `packages/isla-plugin/`, the example `examples/plugins/hello/`|
|`tools/calendar/`|the calendar scene driver, mock comparison report and motion traces|
|`tools/unicode/`|`name_table.py`, the generator of the Unicode ranges `shell/services/text/names.js` drops and caps (QML has no `\p{...}`)|
|`tools/audio/`|`fake-pw-cards.sh`, a stand-in for pw-dump and pw-cli's profile change, so the Settings app's sound cards show in the sandbox over a real host's graph (isla-system's scrubbed fixture) (`docs/sandbox.md`)|
|`tools/vpn/`|`fake-nordvpn.sh`, a stand-in for the `nordvpn` CLI so sandbox tests never touch the real VPN (`docs/sandbox.md`)|
|`tools/lock/`|`sandbox-lock.sh`, the sandbox's lock screen (this checkout's supervisor run directly, its fake PAM stacks, the baker, isla-idle with test timeouts, its dev IPC), and `lock-perf.sh`, the frame rate of its motions and its idle cost (`docs/sandbox.md`)|
|`tools/recorder/`|`fake-gsr.sh`, a stand-in for `gpu-screen-recorder` (an ffmpeg test pattern) for the sandbox, which has no KMS capture (`docs/sandbox.md`)|
|`tools/wallhaven/`|`fake-secret-tool.sh`, a stand-in for libsecret's `secret-tool` so sandbox tests never touch the real keyring (`docs/sandbox.md`)|
|`tools/open/`|`fake-xdg-open.sh`, a stand-in for `xdg-open` (`ISLA_XDG_OPEN`) that logs the link, so sandbox tests never open the host's Steam or browser (`docs/sandbox.md`)|
|`tools/drive/`|`fake_rclone.py` (modules in `lib/`), a stand-in for `rclone` (`ISLA_RCLONE`) with two fake Google accounts and switches for signed out, offline and the upload limit, so sandbox tests never reach Google (`docs/sandbox.md`)|
|`tools/tray/`|`fake_tray.py`, fake tray apps on the sandbox's bus, to fill the panel's tray row (`docs/sandbox.md`)|
|`tools/perf/`|`open-budget.sh`, the GUI thread's load while apps open and at idle, `frame-rate.sh`, the frame rate an island achieves while the hub opens and a glance pages, and `ink-latency.sh`, Annotate's pointer to pixel latency while drawing at 240 Hz, and `binding-rate.sh`, the QML bindings, JavaScript functions and signal handlers run per second through qmlprofiler (`isla-sandbox start --qml-debug PORT`), and `files-stall.sh`, the GUI thread's longest stall while Isla Files goes to a big folder, in the sandbox, normal or `--slow-cpu` (`docs/sandbox.md`)|
|`tools/polkit/`|`real-polkitd-check.sh`, isla-system's polkit agent against the real polkitd binary on a throwaway system bus (signatures, registration, unregistering; nothing authenticates)|
|`tools/monitors/`|`layout-test.mjs`, node tests of `shell/services/monitors/monitors.js` (no overlap after a resolution change in common layouts, exact reverts, Native, the lost EDID rule), run by the flake check `monitors-layout`|
|`tools/guide/`|`drift-check.mjs`, which fails when a bind or a public IPC function has no feature in `shell/services/guide/features.js` (or a feature names a key no bind defines, or lacks its action or glyph), and `drift-test.mjs`, which plants each drift; both run by the flake check `features-guide`. `rows.py` opens every row of both views in the sandbox and checks each opened its feature (`docs/sandbox.md`)|
|`docs/qt.md`|Isla's pinned Qt stack (`nixpkgs-isla`), its binary cache, and how to bump them|
|`docs/terms.md`|the glossary of user-facing terms (English UI, one term per concept)|
|`docs/demo/`|demo mode for screen recordings: what it hides, fake notifications, recording tips|
|`docs/freeze.md`|if the island freezes: Ctrl+Alt+Backspace (`isla-restart`), which kills and restarts it, a core dump in progress included|
|`scripts/quality/`|the quality checker (`nix run .#quality`)|
|`.quality.toml`|its settings: languages, linters, limits, exemptions, qmllint filters|
|`quality-baseline.json`|known violations, which may only shrink|
|`INDEX.md`|generated map of the source files|

Every directory under `shell/` is a QML module, `import qs.<path>` (for
example `import qs.apps.files.quicklook`), so its name is one lowercase word:
a hyphen would not import. Files in one directory see each other without an
import; anything else needs one.

## Flake outputs

- `homeManagerModules.default`: option `modules.isla.enable` (default off) and
  `modules.isla.iconStyle` (`tile`, `mono`, `color`). Isla is the whole
  shell: `palette.enable`, `wallpaper.enable`, `lock.enable`,
  `polkit.enable`, `clipboardPersist` and `bluetooth.defaultAgent` default
  on, each there so a host can turn one off. Expects Hyprland in the same
  Home Manager config. Takes
  Quickshell, the dictionaries and the sandbox from this flake's packages.
  For the calendar and Mail it brings goa-daemon (its D-Bus service file) and the
  Online Accounts panel, unless the host already runs GNOME.
- `nixosModules.default`: option `modules.isla.enable` (default off),
  `modules.isla.lock.enable` (default on: the `isla-lock` PAM service), and
  `modules.isla.focus.enable` with `modules.isla.focus.user` (default off,
  `modules/focus/`): Focus's root half, which blocks the sites in
  `/var/lib/focus/config.json` through `/etc/hosts` on its schedule and
  writes `status.json` for the island, plus the `focus` command.
- `packages.x86_64-linux`: `isla-files`, `isla-calendar`, `isla-mail`, `isla-system`, `isla-idle`,
  `quickshell-webengine`, `qtwebengine`, `isla-motion`, `isla-native`,
  `isla-wallpaper-player`, `web-dictionaries`, `isla-sandbox`, `quality`,
  `site` (the landing page as deployed), `storybook` (the Storybook as
  static files). `quickshell-webengine`,
  `qtwebengine`, `isla-motion`, `isla-native` (on the stock Qt of that pin),
  `isla-wallpaper-player` (its libmpv) and `web-dictionaries` build on
  the `nixpkgs-isla` input, Isla's own Qt pin (`docs/qt.md`); the rest on
  `nixpkgs`, which consumers override.
- `nixosConfigurations.islaos-live`, `islaos-vm`, `islaos` and
  `packages.x86_64-linux.islaos-iso`: islaOS, the bootable ISO, the QEMU
  VM (`nix run .#islaos-vm`) and the installed template (`docs/islaos/islaos.md`).
- `apps.x86_64-linux`: `islaos-vm`, `isla-sandbox`, `quality`, `quality-fast` (the
  gates without qmllint and clippy, what the web areas' CI runs).
- `checks.x86_64-linux.pre-commit` and `devShells.x86_64-linux.default`: the
  pre-commit hook; `nix develop` installs it. `checks.x86_64-linux.site`
  builds the landing page, `checks.x86_64-linux.storybook` the Storybook. `checks.x86_64-linux.isla-native-emoji` is
  `isla-native` with its check phase on: Isla.Emoji's parity and model
  tests on `isla-native.emojiTest`, the emoji-test.txt the shell reads.
  `checks.x86_64-linux.isla-native-wave` runs Isla.Wave's `Cycle` easing
  test the same way, `checks.x86_64-linux.isla-native-wallpaper`
  Isla.Wallpaper's FenceWait and VideoFile tests, and
  `checks.x86_64-linux.isla-native-viewer` Isla.Viewer's picture file and
  zoom math tests. `checks.x86_64-linux.isla-wallpaper-player-fuzz` is a
  libFuzzer pass (fixed seed and run count) over the wallpaper player's
  packet checks and packet handling. `checks.x86_64-linux.isla-files-sandbox`
  is `isla-files` with its ignored tests on: the thumbnail tools' sandbox
  against a hostile stub, and video and PDF thumbnails through it.
  `checks.x86_64-linux.monitors-layout` runs `tools/monitors/layout-test.mjs`,
  and `checks.x86_64-linux.features-guide` the Features drift check
  (`tools/guide/`): a new bind or IPC function needs its feature.
  `checks.x86_64-linux.i18n` is the translation gate (`docs/i18n/README.md`): text in
  a translated area goes through `qsTr`, and `nix run .#i18n-update` refreshes
  the catalogs.

## Testing

Read `docs/sandbox.md` before testing any change. All testing happens in
`isla-sandbox`, never on the live session: do not stop the user's `quickshell`
service, move the real pointer, or `hyprctl reload` the user's Hyprland.

```bash
nix run .#isla-sandbox -- start ./shell
nix flake check --no-build
nice -n 19 nix build --max-jobs 2 --cores 4 .#isla-files .#isla-sandbox
```

`isla-sandbox` and `quickshell-webengine` need the patched QtWebEngine,
which comes from Isla's binary cache (`docs/qt.md`). If `nix build
--dry-run` lists `qtwebengine-*.drv` as to be built, the cache is missing
or the pin moved: that is a Chromium build, never start it by accident.

To try uncommitted changes in the real session, point the consuming
flake's `isla` input at the local checkout (`--override-input isla
path:<checkout>`) and rebuild.

Beyond the sandbox, two headless gates guard the UI against drifting from
the mock (details in `tools/ui/README.md`): `nix run .#storybook-check`
(every story renders, snapshots of key stories) and `nix run .#ui-check`
(shell states diffed against goldens, geometry from the `spec.json` files,
and micro-interaction flows such as Esc layers and Super shortcuts). Both are
slow, run on demand and in CI docs, not in pre-commit. After an intended visual
change, update the shell's goldens with `nix run .#ui-check -- --update` and
Storybook's with `nix run .#ci-storybook-check -- --update`.

## Areas and CI

The repo is three areas that build and ship apart: core (the shell and
everything at the root), site (`site/`) and storybook (`storybook/`).
One CI workflow, `ci.yml`, runs every gate and test on every pull request
and reports as `ci-ok`. A web area reads the core only through the files
its package's fileset names. `docs/areas/README.md` has the table, the
rules and how to add an area.

## Storybook

`storybook/` is the design reference for the shell's components. When a
component's look or motion is in question, its story and `*.spec.json`
are the target: tune the story first (cheap to change, no rebuild of the
shell), then make the QML match it. Stories read tokens and fonts from
the shell's own files and move with a port of `NativeSpring`, so they
never drift from the shell's theme. See `storybook/README.md`.
It is public at design.islaos.org, a static-assets Worker
(`storybook/wrangler.jsonc`) deployed by hand with `wrangler deploy` from
`storybook/`, never from CI; the page never links to code or GitHub.

## Landing page

`site/` is islaOS's site at islaos.org (landing, docs and privacy pages,
rendered in 11 languages from `site/i18n/`), a Cloudflare
static-assets Worker (`site/wrangler.jsonc`), with a second Worker
(`site/redirect/`) sending www.islaos.org and the old isla.aly.engineer
there. The repo keeps its sources split into small files; `site/build.sh`
bundles them into `site/dist/` (gitignored), one css and one js file per
area, and wrangler uploads only `dist/`. Its llms.txt lists
every feature from the shell's own `shell/services/guide/features.js`,
wrapped by `site/registry.sh`, and the build fails when that registry
stops loading. Both
Workers are deployed manually with `wrangler deploy` from `site/`, never
from CI. The page
links to the GitHub repository, its releases and the sponsor page; the
repository is meant to be public. No ISO is published yet: the page says
a new one comes later and promises no date.

## Code quality

`nix run .#quality` runs every gate; CI (`.github/workflows/ci.yml`) runs
it, a `nix fmt` check, `nix flake check` (every test and the coverage
floors) and the UI flows; `docs/quality/README.md` has the levels and how to run
each. The pre-commit hook runs nixfmt and `quality --fast` (everything but
qmllint and clippy). The checker in `scripts/quality` is shared with other
repos; only `.quality.toml` differs.

- Files: at most 100 code lines (tokei) and 10 loose files per directory
  (icon directories exempt, see `.quality.toml`).
- Functions: at most 30 code lines and complexity 15 (lizard for Rust, JS,
  JSX, Python; QML `function` bodies and `onFoo: { ... }` handlers, and
  shell functions too), at most 6 parameters and nesting depth 6.
- No hardcoded colours in QML or stories (use theme tokens), no duplicated
  12-line windows, no em or en dashes anywhere.
- Names: `PascalCase.qml`, `snake_case` for Rust and Python, `kebab-case`
  for everything else.
- Every source file starts with a one-line comment saying what it does
  (after any shebang or pragma). `INDEX.md` is built from these; run
  `nix run .#quality -- --write-index` after adding, moving or
  re-describing a file.
- Linters: qmllint, clippy, rustfmt, statix, deadnix, shellcheck (ratcheted
  per file), nixfmt (must be clean).

The ratchet: `quality-baseline.json` lists the violations that predate the
gates. The check fails on any new violation, on a listed one getting worse,
and on a listed one that improved while the baseline still has the old value:
run `nix run .#quality -- --update-baseline`, which only lowers or drops
entries. Never add to the baseline by hand; fix the code instead.

Review guideline (not lintable, checked by a reviewer before merge):

- One responsibility per file and component; no god components.
- Small interfaces: few properties and functions exposed, the rest private.
- Views depend on services (`shell/services`, the app singletons), never on
  other concrete views' internals.
- Split a growing file by responsibility, not by line count.
- An animated colour (`Behavior on color`, `ColorAnimation`) never fades
  between ends that differ in both alpha and RGB: Qt fades a colour's
  channels apart, so an opaque surface to a fill token, or anything to
  `"transparent"` (black), flashes darker or lighter than both ends.
  Same-RGB ends (a fill token and `Qt.alpha(token, 0)`) and two opaque
  ends (`Theme.over(fill, ground)`) may keep a colour animation; a fill
  whose RGB differs from the surface under it is a `HoverFill`
  (`shell/ui/motion/`, an opacity fade).

## Rules

- English for all code, comments, docs and commits. No em or en dashes.
- User-facing text is English too, in the terms of `docs/terms.md`; dates
  and times use Qt's formatting, never hand-written names.
- No employer names, no personal data.
- Commit titles are `type(scope): lowercase imperative`, at most 50
  characters, with a `- ` bullet body and the last line exactly
  `Co-Authored-By: Claude <noreply@anthropic.com>`.
- `nix fmt` before committing.
