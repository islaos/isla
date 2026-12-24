# Event detail

The calendar app's pane for one event: what it is, who comes and the answer to the invite.

`EventDetail` is the entry. It reads the selected event from the view state, and answers go through `CalendarStore`. A read only event (a reader calendar or a secret address) has no edit, delete or answer.

<!-- pages:start -->

## Small folders

- `hero/`: The coloured head of the pane: calendar chip, actions, title, time and live status.
- `lib/`: The pane's words: the when line, status, reminders, answer counts and guest order.
- `rsvp/`: The answer footer: Yes, Maybe or No, the replying account, the note and why it cannot answer.

## Files

- `DetailBody.qml`: The detail pane's scrolled body: hero, Meet, place, room, focus, attendees, description and facts, each rising in turn.
- `EventDetail.qml`: The calendar app's detail pane: hero, Meet, place, room, attendees, description and facts in a scroll, the RSVP footer, and its menus.
- `Facts.qml`: The detail's facts under a line: the reminder and "In the Work account · you@work.example".
- `InfoLine.qml`: A detail line: an 18 px glyph column and a body (the place with Abrir no Maps, the room, focus time, the description).
- `MeetBlock.qml`: The detail's Google Meet block: 40 px tile, "Google Meet", Join, the link with copy, and "link found in the description" when it came from text.
- `MoreMenu.qml`: The detail's ⋮ menu: Abrir no navegador, Copiar link do evento, Duplicar (not for read-only events).
- `Notes.qml`: The event description in the detail: plain text, folded at 3 lines with "Show full description" / "Show less".
- `People.qml`: The detail's attendees: "7 guests" with the answer counts, then the people in one column, or two when there are more than 3.
- `PersonRow.qml`: One attendee of the detail pane (30 px): initials avatar, name ("You" for me), Organizer or the answer, and the answer's mark.
- `Rise.qml`: Staggered entry of a detail section: fades in from 6 px lower over 280 ms, `order` x 35 ms after the event changes.

<!-- pages:end -->
