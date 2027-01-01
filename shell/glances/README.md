# Glances

The glances: the small live views the pill pages through, one folder per kind.

A glance is one `GlanceDef` (`kit/`): a row in the pill (`GlanceRow`), a mini for a bubble, a card (`GlanceCard`) and quick actions. `Glances.qml` lists them all, plus the plugins' ones. Each island's deck builds its carousel from that list: live activities by `liveRank`, then the ones the user put in the pill, with temporary ones beside them.

State shared with the rest of the shell belongs in a service under [`shell/services`](../services/README.md). State only the glance uses stays in its folder, like `call/Calls.qml`.

- [Adding a glance](../../docs/development.md#adding-a-glance)
- The deck that pages them: [`shell/pill`](../pill/README.md)

<!-- pages:start -->

## Modules

- [`calendar/`](calendar/README.md): The calendar in the pill: the next event, and the Agenda card.
- [`meeting/`](meeting/README.md): The live glance of a meeting: before it starts, during it and just after.
- [`system/`](system/README.md): The CPU, memory, disk, network and temperature numbers in the pill, with a card of graphs.

## Small folders

- `battery/`: The mouse, headset and keyboard battery, and the low battery warning.
- `call/`: A Slack huddle: the live call glance and the ringing one.
- `focus/`: The Focus block state, its card with Unlock and the note when an app is closed.
- `home/`: The resting pill: clock, workspaces, status, and the forms it expands into.
- `kit/`: The base types every glance uses: `GlanceDef`, `GlanceRow` and `GlanceCard`.
- `lyrics/`: The current synced lyric line, with more lines in the card.
- `media/`: What is playing and its controls.
- `nixos/`: The NixOS switch: start it and follow its build and log.
- `notes/`: The Scratchpad: one plain text note.
- `notification/`: A new notification as a temporary row, and the base of temporary rows.
- `parts/`: Shared pieces of glance cards and rows: card layout, head, buttons, keys and time formats.
- `peek/`: A short temporary row for a new song.
- `pending/`: The count of notifications kept for later.
- `recorder/`: The running screen recording, and the note on how it ended.
- `tailscale/`: Tailscale's state, exit node and peers.
- `timer/`: Timer, stopwatch and alarms, and the ringing row.
- `tools/`: The temporary result of the color picker or the text read from a region.
- `vpn/`: The VPN state, on and off, and the country or profile.
- `weather/`: The temperature, condition and rain, with the next hours in the card.

## Files

- `Glances.qml`: The registry of every glance kind (GlanceDef), by name; each island's Deck composes its carousel from it.

<!-- pages:end -->
