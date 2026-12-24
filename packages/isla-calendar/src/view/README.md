# Calendar view

The calendar data derived from the synced events: merged lists, the agenda and the live meeting.

The helper computes it so the island's GUI thread does not. It keeps a copy of the events the island holds: every snapshot sent and every write reply goes through `relay_snapshot` or `relay_reply` in `mod.rs`, in line order under one lock, and the derived events follow. A line sent around them leaves the copy stale. One thread sleeps until the next boundary (a meeting phase, an event ending, midnight).

- Events: [`PROTOCOL.md`](../../PROTOCOL.md), "View"

<!-- pages:start -->

## Small folders

- `engine/`: The derived view's state, with no I/O: the island's copy of the events, the merged list, the agenda and the live meeting, and the events (`view`, `agenda`, `live`) each change sends.
- `machine/`: The live meeting's phases (calendar-final SPEC 6): which meeting, which phase, the next boundary; the old `live/machine.js`, step for step.
- `tests/`: Tests of the derived view: parity with the old JavaScript, the island's copy of the events, and the activity kept across restarts.
- `time/`: Time for the derived view: local days as the island's JavaScript sees them, the boundary thread's wall clock wait, and logind's resume.

## Files

- `act.rs`: The live meeting activity's own state (what LiveCalendar kept as `act`) and the island's actions on it (the `live` request's ops).
- `agenda.rs`: The island's agenda at a moment: today's and tomorrow's events (all day first, then by start) and the next event, as indices into the merged list, and when that next changes; and every day's events, the view's `days`.
- `item.rs`: One event as the island's derived lists need it: the fields `shape.js` turned the wire Event into (title, response, long, focus, meetUrl), keyed by account, calendar and id.
- `keep.rs`: The live meeting activity kept across a helper restart, so a crash does not bring dismissed or snoozed meetings back: `$XDG_STATE_HOME/isla/calendar/live.json`, rewritten whole when it changes; marks older than yesterday are pruned (Act::prune).
- `merge.rs`: The island's event list: the shown events sorted by day, all day first, then by start and title (the island's locale collation), ties by key, and the overlaps between timed ones, found with one sweep.
- `mirror.rs`: The island's copy of the events, kept in step with CalendarModel: the snapshots as sent, the writes it patches in and the removals it drops, and which accounts and calendars it shows (the `view` request).
- `mod.rs`: The island's derived calendar (PROTOCOL.md, "View"): the shown events merged and their overlaps, today's and tomorrow's, the next one, and the live meeting's phases, computed here off the island's GUI thread and pushed when they change.
- `shared.rs`: The view's shared state: the engine under one lock, the island's clock offset, the boundary timer and the sends that keep derived events behind their cause.

<!-- pages:end -->
