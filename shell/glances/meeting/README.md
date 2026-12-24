# Meeting glance

The live glance of a meeting: before it starts, during it and just after.

It follows the phases of `Calendar.meeting`. `live/` reads it for the views and, on each new phase, can bring the focused island back to the meeting and open the waiting room.

- Where the meeting comes from: [`docs/calendar-provider.md`](../../../docs/calendar-provider.md)

<!-- pages:start -->

## Small folders

- `card/`: The waiting room, and the choice between two overlapping meetings.
- `live/`: The live behaviour: phase changes, the room that opens by itself and the pill's local modes.
- `rows/`: One pill row per meeting phase.

## Files

- `MeetingBreath.qml`: The island breathing at a meeting's start: an accent ring and glow around the pill, 2.4 s a cycle.
- `MeetingCard.qml`: The meeting's card on the island or grown from its bubble: the waiting room, or the choice while two meetings clash.
- `MeetingGlance.qml`: The meeting live glance (rank 20): Calendar.meeting through its phases, its row, mini, card and quick actions.
- `MeetingMini.qml`: The meeting bubble's mini: the elapsed time in a call, the countdown ("now" once started), or the ended minutes.
- `MeetingRow.qml`: The meeting live glance's row: one layout per calendar phase, crossfading (Reveal) when the phase changes.
- `menu.js`: The meeting glance's quick actions (calendar-final SPEC 6.2, mock menuOf): the head and the rows for each live phase.

<!-- pages:end -->
