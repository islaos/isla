# Isla

A Dynamic Island style shell for Hyprland, written in Quickshell QML: one pill
at the top center that is the bar, the app launcher, notifications, Spotify,
WhatsApp, Slack, Discord, Telegram and a file manager (Isla Files). An open source (MIT) flake: a Home Manager and NixOS module, and islaOS,
the installable image built on it.

Read `INDEX.md` first: the map of every source file, one line each.

## Layout

|Path|What|
|---|---|
|`shell/`|the Quickshell config; `shell.qml` is the entrypoint|
|`shell/pill/`|the island window and the Activity priority machinery; `deck/` is each monitor's state machine (carousel, open view, idle return, bubbles, temporary glances, menu, edit), `glances/` the pager with its input and dots, `bubbles/`, `menu/` and `edit/` what hangs around the pill|
|`shell/glances/`|the glances, one folder per kind (`home`, `agents`, `calendar`, `timer`, `media`, `lyrics`, `weather`, `vpn`, `system`, `notification`, `peek`, `pending`, `call`, `meeting`), each a GlanceDef with its row, bubble mini, card and quick actions; the pill's carousel shows Home, live and temporary glances, Pending and the ones put in the pill (`glancePill`), the panel's hub all of them; `kit/` the base types, `parts/` shared card parts, `Glances.qml` the registry|
|`shell/panel/`|the panel a click on Home or Super+I opens (ExpandedView), Isla's hub: header, status, media card, tray and tray menu; `hub/` its live strip, glance tiles, app grid, tools and keyboard navigation|
|`shell/settings/`|the island's own settings (Island settings, a section of the Settings app): `body/` their groups (IslandSettingsBody), which the app's Island settings page hosts, and the rows, switches and segmented controls they share|
|`shell/wallpaper/`|the wallpaper: a background layer per output (WallpaperLayer, off unless `modules.isla.wallpaper.enable`), the Control center's Wallpaper and theme page with its picker and tiles, and the `isla-wallpaper` IPC target|
|`shell/appearance/`|the Control center's Appearance page (`isla-theme open`) and its reusable groups (Appearance, Recolor apps with the palette), and the `isla-theme` IPC target|
|`shell/control/`|the Control center screen (Super+C, ControlView): the front (FrontPage) and its pages on a page stack, each page in its own folder (`display/` the Display page: brightness per monitor, night light, Turn off monitors); `tiles/` the tile and its definition, and one file per quick toggle tile (Night light's in `display/`), listed in ControlTiles; `parts/` its rows, groups, sliders, buttons and toast; `states/` the shared loading bar and error line; `sound/` the Sound page with its device groups, app streams and level meter; `network/` the Network page with its groups, network rows, password form and details; `bluetooth/` the Bluetooth page with its adapter group, device rows, battery mark and Other devices; `power/` the Power page with its mode, Keep awake and session groups and their 80 px buttons|
|`shell/osd/`, `shell/notifications/`|the volume, microphone and layout OSDs, notifications (service, banner, history)|
|`shell/launcher/`|the launcher (LauncherView) and its field with the mode chips; one body per mode, picked by the first character: `apps/` (apps and system results, plain text), `calc/` (`=`, the calculator and units), `emoji/` (`:`), `clipboard/` (`>`, history and pins); `system/` the system results (Control center pages, quick toggles, session actions); `parts/` the body contract, notes and key hints|
|`shell/share/`|the screen share picker the portal asks through `isla-share-picker` (SharePicker request state, SharePickerView and its parts)|
|`shell/pairing/`|the Bluetooth pairing card isla-system's agent asks for (PairingView, priority 110, over anything open), its head, code, code field, buttons and its words by request kind|
|`shell/session/`|the session countdown card before Log out, Restart and Shut down (SessionView, priority 105), its GPU-driven ring and the unsaved work rows|
|`shell/scrim/`|the scrim layer (`isla-scrim`, one per monitor) behind cards and overlays outside the island (the pairing card, the countdown, the window switcher), shown while a ScrimHold (`services/island/Scrims`) is on for its monitor|
|`shell/switcher/`|the window switcher (Alt+Tab): Switcher (state, Hyprland's events), its IPC target `isla-switcher`, the overlay window, card, head and keys; `strip/` the workspace groups, window thumbnails and their screencopy previews|
|`shell/ui/`|shared widgets (Glyph, CircleButton, Reveal, Spring, ...)|
|`shell/services/`|cross-cutting singletons: `state/` (IslaState, Theme), `system/` (clock, media, OSD, status, weather, windows, window focus history), `desktop/` (app icons and index), `island/` (Decks, Pending, TimerService, ControlCenter, Scrims and ScrimHold), `audio/` (PipeWire's outputs, inputs and app streams for the Sound page), `network/` (NetworkManager's devices, security and signal words, and the details query for the Network page), `bluetooth/` (Pairing: the agent's requests and the island's pairings; Scan and Discoverable, held by the Control center; the device words and names.js, a device name made safe to show, its Unicode tables generated by `tools/unicode/`), `power/` (the power mode, Keep awake, Game mode, the session actions and countdown, and the `isla-power` IPC target), `display/` (night light through hyprsunset and its schedule, brightness over DDC/CI through ddcutil, the monitors' names, the `isla-night` and `isla-display` IPC), `calendar/` (the calendar provider the glances read), `vpn/` (NordVPN through its CLI), `paseo/` (Paseo's agents through isla-paseo), `sampler/` (the System glance's numbers from isla-system's sampler, watched only while a view shows them), `core/` (CoreProcess, the stdio helper process, and IslaSystem, the isla-system helper), `demo/` (demo mode and its fake notifications), `clipboard/` (cliphist's history, pins, previews and paste), `launcher/` (the calculator over qalc in bubblewrap, the emoji list), `palette/` (the palette writer: sources, matugen, app templates; off unless `modules.isla.palette.enable`), `wallpaper/` (the wallpaper folder and each output's image)|
|`shell/dev/`|test hooks loaded only with `ISLA_DEV=1` (`isladev*` IPC targets)|
|`shell/apps/`|one folder per app (`calendar`, `discord`, `files`, `spotify`, `slack`, `telegram`, `whatsapp`): its singleton and view at the root, parts in subfolders; `web/` is the shared base of the web apps (WebApp, WebAppView), and each web app's injected CSS and JS are partials in its `web/css/` and `web/js/`, listed in order in its singleton|
|`icons/`|the "Isla" GTK icon theme and its generator (`generate.py`)|
|`sandbox/`|`isla-sandbox`, a headless Hyprland harness for testing: `isla-sandbox.sh` picks the sandbox and dispatches, `lib/` holds one file per part (start, stop, compositor, input, slow CPU, ...), `namespace/` the user, mount and pid namespace everything runs in (its holder and entry, its private `/run` and `/dev`), `fakes/` the private system bus with its python-dbusmock services (`templates/`), the private PipeWire, and `fake.py`, the driver of `isla-sandbox fake`|
|`packages/isla-files/`|Rust core of Isla Files (see `DESIGN.md`, `PROTOCOL.md`)|
|`packages/isla-calendar/`|Rust helper of the calendar: GNOME Online Accounts tokens, Google Calendar API, sync, cache, ICS, fake mode (see `PROTOCOL.md`)|
|`packages/isla-paseo/`|Rust helper of the agents glance: the Paseo daemon's WebSocket (agents, prompts, answers), fake mode (see `PROTOCOL.md`)|
|`packages/isla-system/`|Rust system helper: the BlueZ pairing agent (`org.bluez.Agent1`), relayed to the island with default deny; logind's session actions, power profile holds and GameMode's clients; the System glance's sampler (`/proc`, hwmon, NVML through `dlopen`), sampling only while watched, fake mode (see `PROTOCOL.md`)|
|`packages/quickshell-webengine/`|Quickshell patched for QtWebEngine, with `isla-motion` on its QML import path|
|`packages/isla-motion/`|`Isla.Motion`, Isla's C++ QML module: `NativeSpring`, the engine of `shell/ui/Spring.qml` (see `docs/qt.md`, "The animation driver")|
|`packages/isla-native/`|Isla's C++ QML modules outside Quickshell's build, one directory per module, on the shell's `QML_IMPORT_PATH` (its `default.nix` says why): `graph/` is `Isla.Graph`, the System glance's live graphs (`SampleSeries`, a ring of samples, and `Sparkline`, its line and area as scene graph geometry)|
|`packages/qtwebengine-vsync/`|Isla's Qt 6 scope: QtWebEngine patched to pace web views at the screen's refresh rate and to free a moved view's texture on its own render thread, and Qt Quick patched so empty texts stop costing every island move (see `docs/qt.md`)|
|`packages/web-dictionaries/`|the web views' spell checking dictionaries (pt-BR, en-US) as Chromium `.bdic`|
|`packages/isla-site/`|the landing page as deployed: runs `site/build.sh` in a clean build|
|`packages/isla-storybook/`|the Storybook as static files: builds `storybook/` in a clean build, on the shell's theme files|
|`modules/home.nix`|Home Manager module: service, links, portal, icons, binds|
|`modules/hyprland.lua`|Isla's Hyprland binds and rules, appended by the module|
|`modules/share-picker.sh`|`isla-share-picker`, xdg-desktop-portal-hyprland's custom picker: asks the island over IPC (`pickShare`), else hyprland-share-picker|
|`modules/clipboard.nix`, `modules/clip-store.sh`|the clipboard history's watchers (`wl-paste --watch isla-clip-store`: cliphist, 200 items, copies apps mark as passwords skipped, a copy its app clears again soon after dropped, copy times) and `modules.isla.clipboardPersist` (wl-clip-persist, on by default)|
|`modules/nixos.nix`|NixOS module: the Chrome link policy, and i2c access for DDC/CI brightness (`modules.isla.ddc`)|
|`site/`|the islaOS landing page at islaos.org: split static sources, bundled into `site/dist/` by `site/build.sh` on deploy (with llms.txt's feature list generated from `shell/services/guide/features.js`), deployed by hand with its redirect Worker in `site/redirect/` (see `site/README.md`)|
|`storybook/`|Isla's component reference (React stories on the shell's own theme tokens and a port of its spring, with a scrubbable story clock): the target the QML is held to (see `storybook/README.md`)|
|`docs/areas/README.md`|the repo's areas (core, site, storybook): their paths, packages, CI workflows and what each may read from the core|
|`docs/sandbox.md`|how to test, and how to compare the gestures with their mock (`tools/gestures/`)|
|`tools/gestures/`|the gestures scene driver, mock comparison report and frame traces|
|`docs/slack.md`|how Slack's restyle is organized (css and js partials, tokens, `ISLA_SLACK_DEV`) and its selector health check|
|`docs/calendar-provider.md`|the calendar provider singleton the calendar implementation fills (fields, live meeting phases, actions)|
|`docs/calendar.md`|Isla's calendar: its pieces, sign in through GNOME Online Accounts (and what the spike showed), fake data, connecting accounts|
|`docs/paseo.md`|Paseo's agents in the pill: the pieces, what shows where, the duplicate notifications, trying it in the sandbox|
|`tools/calendar/`|the calendar scene driver, mock comparison report and motion traces|
|`tools/unicode/`|`name_table.py`, the generator of the Unicode ranges `shell/services/bluetooth/names.js` drops and caps (QML has no `\p{...}`)|
|`tools/vpn/`|`fake-nordvpn.sh`, a stand-in for the `nordvpn` CLI so sandbox tests never touch the real VPN (`docs/sandbox.md`)|
|`tools/display/`|`fake-ddcutil.sh`, a stand-in for `ddcutil` so sandbox tests never write the real monitors (`docs/sandbox.md`)|
|`tools/tray/`|`fake_tray.py`, fake tray apps on the sandbox's bus, to fill the panel's tray row (`docs/sandbox.md`)|
|`tools/perf/`|`open-budget.sh`, the GUI thread's load while apps open and at idle, and `frame-rate.sh`, the frame rate an island achieves while the hub opens and a glance pages, in the sandbox, normal or `--slow-cpu` (`docs/sandbox.md`)|
|`docs/qt.md`|Isla's pinned Qt stack (`nixpkgs-isla`), its binary cache, and how to bump them|
|`docs/terms.md`|the glossary of user-facing terms (English UI, one term per concept)|
|`docs/demo.md`|demo mode for screen recordings: what it hides, fake notifications, recording tips|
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

- `homeManagerModules.default`: options `modules.isla.enable` (default off),
  `modules.isla.iconStyle` (`tile`, `mono`, `color`), and, default on so
  Isla is the whole shell, `modules.isla.clipboardPersist`
  (wl-clip-persist), `modules.isla.palette.enable` (Isla writes the
  palette, `docs/themes.md`), `modules.isla.wallpaper.enable`,
  `modules.isla.lock.enable`, `modules.isla.polkit.enable` and
  `modules.isla.bluetooth.defaultAgent`. Expects Hyprland in the same Home
  Manager config. Takes Quickshell,
  the dictionaries and the sandbox from this flake's packages.
  For the calendar it brings goa-daemon (its D-Bus service file) and the
  Online Accounts panel, unless the host already runs GNOME.
- `nixosModules.default`: option `modules.isla.enable` (default off), and
  `modules.isla.ddc.enable` with `modules.isla.ddc.users` (default off):
  i2c and its group for the brightness sliders and keys.
- `packages.x86_64-linux`: `isla-files`, `isla-calendar`, `isla-paseo`, `isla-system`,
  `quickshell-webengine`, `qtwebengine`, `isla-motion`, `isla-native`,
  `qtimageformats`, `web-dictionaries`, `isla-sandbox`, `quality`, `site`
  (the landing page as deployed), `storybook` (the Storybook as static
  files). `quickshell-webengine`, `qtwebengine`,
  `isla-motion`, `isla-native` and `qtimageformats` (both on the stock Qt
  of that pin) and `web-dictionaries` build on
  the `nixpkgs-isla` input, Isla's own Qt pin (`docs/qt.md`); the rest on
  `nixpkgs`, which consumers override.
- `apps.x86_64-linux`: `isla-sandbox`, `quality`, `quality-fast` (the
  gates without qmllint and clippy, what the web areas' CI runs).
- `checks.x86_64-linux.pre-commit` and `devShells.x86_64-linux.default`: the
  pre-commit hook; `nix develop` installs it. `checks.x86_64-linux.site`
  builds the landing page, `checks.x86_64-linux.storybook` the Storybook.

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

## Areas and CI

The repo is three areas that build and ship apart: core (the shell and
everything at the root), site (`site/`) and storybook (`storybook/`).
Each has one CI workflow that runs only when its paths change:
`core.yml` (full gates, native tests), `site.yml` and `storybook.yml`
(their build plus `nix run .#quality-fast`). A web area reads the core
only through the files its package's fileset names. `docs/areas/README.md` has
the table, the rules and how to add an area.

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

`site/` is the islaOS promotional page at islaos.org, a Cloudflare
static-assets Worker (`site/wrangler.jsonc`), with a second Worker
(`site/redirect/`) sending www.islaos.org and the old isla.aly.engineer
there. The repo keeps its sources split into small files; `site/build.sh`
bundles them into `site/dist/` (gitignored), one css and one js file per
area, and wrangler uploads only `dist/`. Its llms.txt lists
every feature from the shell's own `shell/services/guide/features.js`,
wrapped by `site/registry.sh`, and the build fails when that registry
stops loading. Both
Workers are deployed manually with `wrangler deploy` from `site/`, never
from CI. The repo is private, so the page never links to code or GitHub.
islaOS's installable image does not exist yet: the page marks everything
that needs it as Coming.

## Code quality

`nix run .#quality` runs every gate; CI (`.github/workflows/core.yml`, skipped when only another area changes, see `docs/areas/README.md`) runs
it, plus a `nix fmt` check, on pushes to `main` and `ci/*` branches and on
pull requests to `main`. The pre-commit hook runs nixfmt and
`quality --fast` (everything but qmllint and clippy). The checker in
`scripts/quality` is shared with other repos; only `.quality.toml` differs.

- Files: at most 250 code lines (tokei) and 10 loose files per directory
  (icon directories exempt, see `.quality.toml`).
- Functions: at most 60 code lines and complexity 15 (lizard for Rust, JS,
  Python; QML `function` bodies and `onFoo: { ... }` handlers too).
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
