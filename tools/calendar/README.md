# Calendar scenes: mock vs sandbox

The scene driver that compares the calendar in the sandbox with the calendar mock.

`tools/calendar/` plays the 66 scenes of the calendar mock
(`~/isla-mocks/calendar-final`, SPEC sections 13 and 14) in
`isla-sandbox`, shoots each end state, puts it beside the mock's reference
shot, and compares four motions frame by frame. It reuses
`tools/gestures/` (the step language of `lib/steps.sh`, `lib/island_box.py`
and the metrics of `compare_traces.py`).

## Run

```bash
nice -n 19 nix build --max-jobs 2 --cores 4 .#isla-calendar -o /tmp/cal
nix build .#isla-sandbox -o /tmp/sb && export ISLA_SANDBOX_BIN=/tmp/sb/bin/isla-sandbox
export ISLA_DEV=1 ISLA_CALENDAR_FAKE=1 ISLA_CALENDAR_BASE=2026-10-06 ISLA_CALENDAR_BIN=/tmp/cal/bin/isla-calendar
rsync -a --delete shell/ /tmp/cal-shell/           # a frozen copy: Quickshell reloads on every
eval "$($ISLA_SANDBOX_BIN start /tmp/cal-shell)"   # file change, which resets the clock and store

tools/calendar/run-scenes.sh                     # all 66, about 8 min; or ids: card-today live-wait
tools/calendar/compare_report.py                 # /tmp/calendar-compare/index.html

tools/calendar/trace-shell.sh                    # every motion of motions.steps (sandbox)
for s in card-today glance-bubble-open glance-bubble-wait live-timeline; do
  tools/calendar/trace-mock.sh "$s"              # the mock in live mode (agent-browser)
done
tools/calendar/compare_traces.py                 # settle, overshoot, RMS, SVG plots
tools/calendar/compare_report.py                 # again, to link the plots

$ISLA_SANDBOX_BIN stop
```

After an edit under `shell/`, sync the copy again and `$ISLA_SANDBOX_BIN restart`.
`ISLA_CALENDAR_FIXTURE=/path/mock.json` runs the helper on another fixture
than the packaged one (PROTOCOL.md, fake mode).

The mock is served with
`python3 -m http.server 8791 --bind 127.0.0.1 --directory ~/isla-mocks`
(`trace-mock.sh` starts it when nothing answers on 8791). The reference
shots are the mock's `shots/<id>.png`; regenerate them only with its
`tools/shoot.sh`.

## Files

| File | What |
|---|---|
| `run-scenes.sh` | plays the scenes: `OUT/shell-<id>.png` (DP-2 whole) and `results.tsv` (id, status ok, errors, unsupported or no-shot, detail) |
| `scenes/<group>.steps` | one `scene <id>` block per mock scene, by mock group (glance, card, app, compose, accounts, states, live, notices, system); `base.steps` runs after every reset |
| `lib/cal-steps.sh` | the calendar's step words (`at`, `helper`, `view`, `call`, `act`, `store`, `speed`, `bubble`, `until`, whole-monitor `shot`, `twomon`) over the gestures ones |
| `lib/world.sh` | the reset between scenes: views and bubbles closed, `isladevstate reset`, the store and its fake helper back to the fixture |
| `lib/scene_meta.py` | each scene's group, `at` moment and crop, read from the mock (manifest order) |
| `compare_report.py` | the report: per scene mock and sandbox cropped to the island (the mock viewer's crop), status, reasons, motion links |
| `verdicts.tsv` | manual verdicts (id, ok/differs/unsupported/no-shot, one-line reason); they win over the automatic hint |
| `motions.steps` | the motions (`motion`), extra movements of one trace (`alias`) and how long to record each mock scene (`mock`) |
| `trace-shell.sh`, `trace-mock.sh`, `compare_traces.py` | per-frame island and bubble shapes in the sandbox (`isladevtrace`) and in the mock, then the comparison |

## How a scene is played

Each scene starts from a reset world, then the island's time is set to the
scene's `at` (`isladevclock set`), then its steps run. The mock's static
shot is the end state after its `run` with the clock frozen at the scene's
last `clock.set`; the live steps let the phase arrive on its own, then jump
the clock to that moment. The steps mirror the mock's `run`: where the mock
calls its components' functions (`app.select`, `panel.toggleCal`,
`card.toggle`), the sandbox calls the same functions on the QML items
(`view`, `call`), reachable through the dev registry
(`shell/dev/calendar/ViewHook.qml`); clicks, right clicks and keys go
through the sandbox input. The dev IPC is `isladevcalendar`
(`shell/dev/calendar/SceneDev.qml`: `reset`, `request` for the fake
helper's `fakeState`, `fakeOffline`, `fakeGoa`, `fakeInvite`, `fakeDelay`,
`speed`, `call`, `act`, `store`, `status`) next to `isladevclock` and
`isladevcaldump`.

Compare the island region only (SPEC 14): same tier height and radius, same
width within 4 px, same content and order. Text renders differently in
Chromium and Qt; the sandbox wallpaper and windows differ from the mock's
desk.

<!-- pages:start -->

## Small folders

- `lib/`: The calendar's step words, the reset between scenes and the report's page and verdicts.
- `scenes/`: One `.steps` file per group of the mock's scenes.

## Files

- `compare_report.py`: Writes /tmp/calendar-compare/index.html: per calendar mock scene the mock shot beside the sandbox shot, cropped to the island, with a status and reasons.
- `compare_traces.py`: Compares the calendar's sandbox frame traces with the mock's per named motion (tools/gestures/compare_traces.py's metrics and SVG plots).
- `run-scenes.sh`: Plays the calendar mock's scenes (scenes/*.steps) in a running isla sandbox and screenshots each end state for compare_report.py.
- `trace-mock.sh`: Plays a calendar mock scene in live mode and records the island's and the bubbles' shapes on every animation frame as JSON lines.
- `trace-shell.sh`: Plays named calendar motions (motions.steps) in a running isla sandbox while isladevtrace records DP-2's deck on every frame.
- `words.test.mjs`: The calendar's quick add and "Go to" parsers read Portuguese words in Portuguese, and English ones as before.

<!-- pages:end -->
