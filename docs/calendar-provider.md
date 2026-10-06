# The calendar provider

The island has no calendar of its own. Its Calendário glance (row, bubble
mini, Agenda card, quick actions), the "próximo evento" module of the
expanded pill and the meeting live activity all read one singleton,
`shell/services/calendar/Calendar.qml` (`import qs.services.calendar`).
It fetches nothing: a calendar implementation fills it. While it is empty
(`ready: false`, the default) those glances and the module are hidden.

## What the implementation sets

| Property | Type | Meaning |
|---|---|---|
| `ready` | bool | data is loaded; false hides the Calendário glance and the event module |
| `today` | array of events | today's events, sorted by start |
| `tomorrow` | array of events | tomorrow's events, sorted by start |
| `meeting` | live meeting or null | the meeting the island escalates now; null hides the live glance |
| `backend` | QtObject | receives the actions below |

`next` is derived: the first event of `today` then `tomorrow` that has not
ended and is not all day.

Event:

```js
{ id, title, start: Date, end: Date, allDay, calendar, color, location,
  meetUrl, meetCode, account,                 // the address the link opens with
  organizer: { name, avatar },
  attendees: [{ name, avatar, response, self }],
  response }                                  // own RSVP
// response: "accepted" | "declined" | "tentative" | "needsAction"
```

Live meeting (calendar-final SPEC 5.1.1 and 6: the calendar owns the
phases, the island owns the mechanics):

```js
{ event, phase, options, joinedAt, endedAt }
// phase: "arrive" (T-10), "count", "wait" (T-2, the waiting room opens by
// itself from a passive pill), "start" (T0), "late" (T+3), "call" (after
// Entrar; joinedAt ms), "ended" (shown 4 s; endedAt ms), "conflict"
// (options: the two events)
```

The island turns the phase into a live glance at the front of the carousel
(rank 20, under a call), the rest target, the waiting room that opens by
itself, the accent pager dot over an open view, the 2.4 s breath at T0 and
the bubble pulse from T-2 to T+3.

## Actions

The glances call these on `Calendar`; each forwards to the same-named
function of `backend` when it has one.

| Call | From |
|---|---|
| `join(id)` | Entrar (row, card, waiting room, quick actions) |
| `snooze(id, minutes)` | Adiar 1 min (waiting room), Adiar lembrete 5 min, Adiar 5 min |
| `decline(id)` | Não vou |
| `choose(id)` | the conflict card: an event id, `"both"`, or `"later"` |
| `openApp()` | Abrir a agenda, the card's foot row |
| `openEvent(id)` | a row of the Agenda card |

## Testing without a calendar

`ISLA_DEV=1` loads `isladevcal fill` / `clear` (the mock's agenda) and
`isladevmeet phase <name>` (each live phase; pass `phase -- wait`, since
`qs ipc` reads a bare `wait` as its own command). Both fill this singleton
with a logging backend; see `shell/dev/`.
