# Agenda card

The card of the Calendar glance: today's and tomorrow's events, with details and RSVP inline.

`session/` holds the open row, the focus and the list model; `list/` only draws it.

<!-- pages:start -->

## Small folders

- `list/`: The scrolling list: event rows, the open row's details, section and fold lines and overlap brackets.
- `session/`: The card's state, keys and the model the list is built from.

## Files

- `AgendaCard.qml`: The Agenda card's body: status strips, header, all-day chips, today and tomorrow in the list box (or the empty day), the footer, and its keys.
- `AgendaFooter.qml`: The Agenda card's footer: New event (N) and Open calendar (A) side by side, 40 tall; an empty day keeps only Open calendar.
- `AgendaHead.qml`: The Agenda card's header slot: the title line revealed at 60 ms, with today's headline.
- `AgendaHeader.qml`: The Agenda card's header: day tile, long date and what is left of the day, New event and Open calendar, and the chevron back into the bubble or the panel.
- `AllDayChips.qml`: Today's all-day events as chips under the Agenda card's header, the calendar's glyph in its colour; a click opens the event.
- `EmptyDay.qml`: The Agenda card on a day with nothing scheduled: Free day, tomorrow's first event (or that it is free too) and New event.
- `StatusStrip.qml`: One status strip on top of the Agenda card: offline (Try again), an account to sign in again, blocked by its admin, or read only (ICS).
- `StatusStrips.qml`: The status strips of the Agenda card: offline, and an account that needs care (reauth, blocked or ICS).

<!-- pages:end -->
