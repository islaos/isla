# Calendar glance

The calendar in the pill: the next event, and the Agenda card.

The data comes from the `Calendar` provider in `shell/services/calendar/`; the glance shows while it is ready. `glance.js` decides what the row and bubble say at a given time.

- Behaviour: [`docs/calendar.md`](../../../docs/calendar.md)
- The provider: [`docs/calendar-provider.md`](../../../docs/calendar-provider.md)

<!-- pages:start -->

## Modules

- [`card/`](card/README.md): The card of the Calendar glance: today's and tomorrow's events, with details and RSVP inline.

## Small folders

- `home/`: The Calendar's Home widget: the next event, and its day at Large.
- `widgets/`: Small calendar parts shared with the meeting glance: clock, buttons, chips, faces and date words.

## Files

- `CalendarBody.qml`: The body of the Calendar card: the agenda, an accounts card or the waiting room, loaded by `kind`.
- `CalendarCard.qml`: The Calendar card: the agenda card, the accounts cards when signed out or an account needs care, the waiting room grown from the bubble.
- `CalendarGlance.qml`: The Calendar glance: its row, bubble mini, agenda card and quick actions, shown whenever the calendar provider runs.
- `CalendarLead.qml`: The lead of the Calendar row: a glyph (spinning while loading) or the event's dot.
- `CalendarMarks.qml`: The trailing marks of the Calendar row: the invite tag, the account mark, offline and alert glyphs.
- `CalendarMini.qml`: The Calendar bubble's mini: the call's elapsed time, a meeting's countdown, the next start, "now", or a glyph.
- `CalendarRow.qml`: The Calendar row in the pill (32): a lead dot or glyph, the short title, "when" in the accent, the rest, trailing marks and the fuse.
- `actions.js`: The Calendar glance's quick actions (calendar-final SPEC 5.1): the head and the rows built from the next event.
- `glance.js`: What the Calendar glance and its bubble mini say at `now`: the mock's glanceModel() and bubbleMini() over the Calendar provider.

<!-- pages:end -->
