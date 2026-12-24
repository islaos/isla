# Development hooks

Test hooks, loaded only with `ISLA_DEV=1`.

They are IPC targets named `isladev*` that fake data, drive the island and report its state as JSON, for the sandbox and its scripts. `DevHooks.qml` creates them. A new hook is a file in its area's folder and, for a new one, a line there.

Product code must not depend on anything here, since a normal run never loads it.

- Using them: [`docs/sandbox.md`](../../docs/sandbox.md)

<!-- pages:start -->

## Small folders

- `annotate/`: Annotate's drawing latency.
- `bluetooth/`: Pairing against the sandbox's fake devices.
- `calendar/`: The calendar's clock, data and scenes.
- `display/`: Fake monitor resolutions.
- `glances/`: Fake data for the calendar, media, recorder, system and weather glances.
- `guide/`: Running a row of the Features map and reporting what opened.
- `input/`: Finding input still live in hidden views.
- `live/`: Fake meeting phases.
- `mail/`: Fake messages and account states for Mail.
- `notify/`: Sample notifications.
- `perf/`: Frame times, GUI thread stalls and in-use dots for measurements.
- `power/`: A test locker and the power states as JSON.
- `tools/`: Color picker and text recognition results without their tools.
- `viewer/`: Isla Viewer's status and timings.
- `wallpaper/`: Moving wallpaper and Workshop state as JSON.

## Files

- `BubbleDev.qml`: Dev IPC (target isladevbubble): detach, open, close and merge bubbles, and hang a fake ear, for scene scripts.
- `DeckDev.qml`: Dev IPC (target isladev): a monitor's deck state as JSON, for scene scripts and frame traces.
- `DevHooks.qml`: Dev only (ISLA_DEV=1): the island's test hooks, one IpcHandler per area, for the sandbox and its scene scripts.
- `GlancesDev.qml`: Dev IPC fakes for the static glances (timer, calendar, media, weather, system), for the sandbox and its scene scripts.
- `InputDev.qml`: Dev IPC (target isladevinput): opens the quick actions card, drives edit mode and scrubs the wheel on a monitor's island, for scene scripts.
- `LiveDev.qml`: Dev IPC for the live glances: a fake Slack huddle and invite (isladevcall); the meeting phases (isladevmeet) are MeetDev's.
- `NotifyDev.qml`: Dev IPC (target isladevnotif): real notifications through the daemon, a fake track peek, fake Pendentes items.
- `PanelDev.qml`: Dev IPC (target isladevpanel): opens the panel, the notifications screen or the Control center on a monitor's deck, reports the hub, fakes their data.
- `StateDev.qml`: Dev IPC (target isladevstate): island settings, a clean reset, a held fake hover and an immediate idle return, for scene scripts.
- `TraceDev.qml`: Dev IPC (target isladevtrace): per-frame JSON lines of a monitor's deck (as isladev deckState builds them) for motion comparisons.

<!-- pages:end -->
