# Testing Isla in the sandbox

All Isla testing happens in `isla-sandbox`, never on the live session: do not
stop the `quickshell` service, move the real pointer, or `hyprctl reload` the
user's Hyprland. The sandbox is a headless Hyprland of its own with monitors
DP-2 (2560x1440 at 0,0) and DP-4 (1920x1080 at 2560,0), a private D-Bus
session and XDG dirs under `/tmp/isla-XXXXXX`. It runs the same Quickshell
binary and environment as the service, minus the service's NVIDIA pins
(`__EGL_VENDOR_LIBRARY_FILENAMES`, `VK_DRIVER_FILES`), with `-p <config dir>`.
The web views' spell checking dictionaries are the checkout's
(`QTWEBENGINE_DICTIONARIES_PATH`, from `packages/web-dictionaries`).

`isla-sandbox` is on PATH after `switch` in host-config. From a checkout of this
repo (or a worktree) that changes it: `nix run .#isla-sandbox -- <command>`.

```bash
isla-sandbox start <checkout>/shell     # prints export lines
S="isla-sandbox -s /tmp/isla-XXXXXX"   # or export ISLA_SANDBOX
$S shot DP-2 full.png                  # whole monitor
$S shot DP-2 "980,0 600x120" pill.png  # x,y relative to that monitor
$S move 1280 15                        # pointer, layout coordinates; hover follows
$S click; $S scroll 3; $S key Escape; $S type "fire"
$S click back; $S click forward        # mouse side buttons
$S hold ctrl; $S press; $S move 900 700; $S release; $S hold   # Ctrl+drag
$S qs ipc call isla toggleLauncher
$S notify "Title" "Body"               # notify-send on the sandbox bus
$S restart                             # Quickshell again, after QML edits
$S run <cmd>                           # anything with the sandbox env
$S stop                                # kills all it started, deletes the dir
```

`scroll` sends mouse wheel notches only. A touchpad's pixel stream goes
through the dev IPC (`ISLA_DEV=1`): `$S qs ipc call isladevinput wheel
DP-2 "30 30 30 30"` feeds those deltas to the pill's wheel, which settles
150 ms later as after a real stream.

Start options: `--with-logins` copies the WhatsApp, Slack, Discord and Telegram web profiles and
the Spotify client id into the sandbox (copies, deleted on stop), so Spotify
shows its signed-out card; `--with-spotify-login` also copies the Spotify
token and sets `ISLA_SPOTIFY_NO_REFRESH=1`; `--devtools PORT` serves
QtWebEngine DevTools on 127.0.0.1:PORT; `--env K=V` adds environment, and
`ISLA_*` variables of the caller pass through.
Logs: `$DIR/quickshell.log`, `$DIR/r/hypr/*/hyprland.log`.

`ISLA_SANDBOX_QUICKSHELL=/abs/path/bin/quickshell` starts another Quickshell
than the service's, e.g. this checkout's `nix build .#quickshell-webengine`
when a change touches the Qt stack (`docs/qt.md`).

The monitors run at 60 Hz. To test frame pacing at the desk's rates, set
them on the sandbox's compositor (never the user's) and restart Quickshell
so the web views pick them up:

```bash
$S hyprctl keyword monitor DP-2,2560x1440@155,0x0,1
$S hyprctl keyword monitor DP-4,1920x1080@240,2560x0,1
$S restart
```

A few seconds after the restart each island logs its rates in
`$DIR/quickshell.log` (`isla: DP-2 155 Hz, animations ... fps, frames
156 fps`; see `docs/qt.md`, the startup check). The sandbox renders on
Mesa, where Qt already picks the threaded render loop; the desk's NVIDIA
driver did not, so a probe on the live session (a separate tiny
Quickshell, never the service) is the only test of that path.

Limits:

- It needs a DRM card with no monitor connected (here the Intel iGPU) for
  buffers, and it refuses to start if the user can read a keyboard or mouse
  device. Override the card with `ISLA_SANDBOX_DRM_DEVICE`.
- No audio (no PipeWire), no tray apps, no MPRIS players unless started with
  `run`. Volume and media views show their empty states.
- A copied WhatsApp session uses the same device identity as the live one.
  Keep its use short, and check that the live view is still signed in after.
- A copied Spotify token works until its access token expires (at most an
  hour), then the sandbox signs out. It must never refresh: Spotify rotates
  the refresh token on use and revokes the old one, which signs the live
  session out. `ISLA_SPOTIFY_NO_REFRESH=1` stops the refresh; never drop it
  while the token is a copy.
- Apps it opens (`xdg-open`, launcher entries) run in the sandbox, not on
  the real screens.
- The VPN glance drives the real `nordvpn` CLI, so a connect from the
  sandbox would move the desk's own traffic. Start it with
  `ISLA_NORDVPN=$PWD/tools/vpn/fake-nordvpn.sh` (an `ISLA_*` variable,
  passed through): the fake keeps its state under
  `$XDG_RUNTIME_DIR/isla-fake-nordvpn` (`ISLA_FAKE_NORDVPN_DIR`), connects
  in 2 s, and starts logged out with `ISLA_FAKE_NORDVPN_LOGGED_OUT=1`.

## Measuring the GUI thread's load

Everything an island computes for a frame (animations, springs, bindings,
layout) runs on Quickshell's GUI thread, on the CPU; the GPU only draws.
When that work outgrows a frame (4.2 ms at 240 Hz) the island stutters,
and slower CPU clocks (a power-saver profile) make it worse.
`tools/perf/open-budget.sh` measures it: it opens and closes each app on
DP-2 and reports, per app, their mean, and with nothing happening, the
share of the time the GUI thread was busy and the instructions it retired.

```bash
PERF=$(nix build --no-link --print-out-paths --inputs-from . nixpkgs#perf)/bin/perf
ISLA_SANDBOX=$DIR PERF=$PERF tools/perf/open-budget.sh 3
# Slack 21% 1601M  ...  mean 18% 1385M  idle 0% 1M
```

Set the desk's refresh rates first (above), and start the sandbox with
`--env ISLA_PASEO_BIN=false` unless the agents matter: its `isla-paseo`
otherwise reaches the real Paseo daemon, and any running agent keeps the
agents glance animating. Judge by the instructions: the busy share moves
with the host's load and CPU power profile, the instruction count barely.
Compare two versions in the same sandbox, one right after the other.

## Comparing the gestures with their mock

`tools/gestures/` drives the sandbox through the scenes of the gestures mock
(`isla-mocks/gestures-final`, SPEC section 10) and compares the results.
Start the sandbox with `ISLA_DEV=1` (the scenes use the dev IPC of
`shell/dev/`), then:

```bash
tools/gestures/run-scenes.sh rest open-home ws-flash  # no ids: all 87
tools/gestures/compare_report.py                      # /tmp/gestures-compare/index.html
tools/gestures/trace-shell.sh click-open              # per-frame deck trace (isladevtrace)
tools/gestures/trace-mock.sh open-home                # the same from the mock, agent-browser
tools/gestures/compare_traces.py click-open           # settle, overshoot, RMS, SVG plot
```

- Scenes are `tools/gestures/scenes/<group>.steps`, one `scene <id>` block per
  mock scene in a small step language (`lib/steps.sh` lists it: `ipc`,
  `glance`, `move @pill`, `drag`, `click`, `wait`, `shot`, `twomon`,
  `expect-unsupported`, ...). Each scene starts from a reset world
  (`lib/world.sh`) plus `scenes/base.steps`, the mock's fake data.
- The sandbox pointer is hidden (`cursor:invisible` in its own compositor) so
  it never shows in a shot.
- Manual verdicts go in `tools/gestures/verdicts.tsv`; the report adds
  automatic hints (the black shapes at the top of both shots, width and
  height deltas) and links the motion plots under their scene.
- Motions are `tools/gestures/motions.steps`. `isladevtrace start DP-2 PATH`
  and `stop` (`shell/dev/TraceDev.qml`) record one `deckState` line per frame,
  bubbles and ears included (`deck.bubbles.trace()`), plus the `gesture` and
  `hovered` flags. A motion may align on the pointer's `release` (drags) and
  cut at a window (`wheel`); `compare_traces.py --dir DIR --out DIR` also
  prints each curve's RMS as a fraction of its travel (a different spring
  versus a different end size) and, for a later movement, its start after the
  first one (hold and dwell times). Run the bubble motions last: a bubble
  removed while hovered can leave the deck hovered, its timers paused.
- A checkout that changes the sandbox runs its own build:
  `nix build .#isla-sandbox -o /tmp/sb` and `ISLA_SANDBOX_BIN=/tmp/sb/bin/isla-sandbox`.

## Home's hub

The panel is the hub (`mocks/home-hub`, option A, and its `PLAN.md`).
`tools/gestures/scenes/hub.steps` holds its scenes, played like the
gestures ones (`run-scenes.sh hub-open hub-busy hub-keys ...`); they set
`glancePill` empty, the slim carousel every user starts with, since
`isladevstate reset` puts the mock's glances in the pill. `hub-busy` and
`hub-dp4-150` raise an agent prompt, so start the sandbox with the fake
Paseo helper (`docs/paseo.md`). Three dev calls check what a shot cannot:

```bash
$S qs ipc call isladevpanel hub DP-2           # {"open":true,"height":622,"sections":["status:3",...],"focus":"glances:4",...}
$S qs ipc call isladevpanel tile DP-2 timer    # opens a glance from the hub, as its tile does
$S qs ipc call isladevpanel chip DP-2 notif:1  # opens a live strip entry, as its chip does
```

The panel must stay under 640 px tall at 100% in its busiest state (a
call, notifications, the running timer, media, every tile): 1920x1080 at
interface size 150% leaves 720 layout px (`hub-dp4-150`). Measure the
open with `tools/perf/open-budget.sh 3 toggleHome:toggleHome` against the
same run on `main`.

The sandbox has no tray apps. `tools/tray/fake_tray.py N` puts N fake
ones on its bus (its header has the `run` line), enough to fill the tray
row past its "+N" button.
