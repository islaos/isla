# The calendar provider

The island's Calendar glance (row, bubble mini, Agenda card, quick
actions), the "next event" module of the expanded pill and the meeting
live activity all read one singleton, `shell/services/calendar/Calendar.qml`
(`import qs.services.calendar`). It fetches nothing. Isla's calendar
(`shell/apps/calendar`, the `isla-calendar` helper behind it) fills it; the
dev IPC (`shell/dev/`) can fill it with a logging backend instead. While it
is empty (`ready: false`, the default) those glances and the module are
hidden.

## What the implementation sets

| Property | Type | Meaning |
|---|---|---|
| `ready` | bool | the provider runs; false hides the Calendar glance and the event module |
| `today` | array of events | today's events: all day first, then by start |
| `tomorrow` | array of events | tomorrow's events, same order |
| `meeting` | live meeting or null | the meeting the island escalates now; null hides the live glance |
| `status` | string | `ok`, `loading` (first sync: skeletons), `offline` (cached data), `signedOut` (no connected account: the glance says "Connect account" and its card is the connect card) |
| `notice` | object or null | `{ kind, account, accountId, at }`: the status strip and the glance's alert mark. `kind`: `offline` (`at`: Date of the data shown), `reauth`, `blocked`, `ics` |
| `multiAccount` | bool | two or more connected accounts: rows draw the account mark |
| `backend` | QtObject | receives the actions below |

`next` is derived: the first event of `today` then `tomorrow` that has not
ended, is not all day or long and is not declined.

Event (the app's own views use the same shape):

```js
{ id, title, start: Date, end: Date, allDay,
  long,                    // timed and 8 h or more (a reminder kept on the
                           // calendar for the day or the week): the island
                           // shows it with the all-day events, never as now,
                           // next, an overlap or a live meeting
  calendar,                // calendar name ("Reservations team")
  calendarId, color,       // the calendar's colour, legible on black (Isla's override wins)
  primary,                 // on the account's primary calendar
  account,                 // the address the links open with (authuser)
  accountId, accountLabel, // "Work"
  accountGlyph,            // the account's mark glyph (briefcase, person)
  location, room, description, htmlLink,
  meetUrl, meetCode, meetSource,   // "conferenceData" | "location" | "description" | ""
  organizer: { name, email, avatar, self },
  attendees: [{ name, email, avatar, response, self, organizer, optional }],
  response,                // own RSVP: "accepted" | "declined" | "tentative" | "needsAction"
  invite,                  // an invite I have not answered (response == needsAction)
  invitedAs,               // the address I was invited as
  readOnly,                // reader calendar or ICS: no edit, delete or RSVP
  focus,                   // focus time (never counts as an overlap)
  recurring, recurringEventId, recurrence, recurrenceText,  // "Weekdays"
  reminders,               // popup minutes, effective ([10])
  overlaps }               // ids of the visible, timed, not long, not declined events it overlaps, any account
```

`avatar` is "" (the Calendar API has no pictures): views draw initials.

Live meeting (calendar-final SPEC 5.1.1 and 6: the calendar owns the
phases, the island owns the mechanics):

```js
{ event, phase, options, joinedAt, endedAt, switchTo }
// phase: "arrive" (T-10, 5 s), "count", "wait" (T-2, the waiting room
// opens by itself from a passive pill), "start" (T0), "late" (T+3, the
// 56 px row), "lateMin" (T+10, or folded by a snooze or "5 min late"),
// "call" (after Join; joinedAt ms), "ended" (shown 4 s; endedAt ms),
// "conflict" (options: the two events)
// switchTo: in a call, { event, at: ms } when another meeting starts
// within 10 min ("Refinement → Lock vendor in 1:50 [Switch]"), else null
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
| `join(id)` | Join (row, card, waiting room, quick actions) |
| `snooze(id, minutes)` | Snooze 1 min (waiting room, until T+3), Snooze reminder, Snooze 5 min |
| `decline(id, note)` | Decline (with the note chip's text, or none) |
| `dismiss(id)` | Dismiss (the waiting room from T+3, quick actions, the late row's x): the island stops showing that meeting until Isla restarts; no reply is sent |
| `choose(id, note)` | the conflict card: an event id (the other one is declined with `note`), `"both"`, or `"later"` |
| `late(id, minutes)` | 5 min late (writes the note, folds the activity) |
| `leave(id)` | Left the call |
| `switchTo(id)` | Switch (in a call, the next meeting) |
| `rsvp(id, response)` | Yes / Maybe / No on an invite (peek, banner) |
| `copyLink(id)`, `openMaps(id)`, `openInBrowser(id)` | quick actions, peek |
| `openApp()` | Open calendar, the card's A |
| `openEvent(id)` | Details, a row of the Agenda card |
| `newEvent()` | New event, the card's N |
| `resolve(action)` | the status strip: `retry`, `reauth`, `options`, `connect` |

## Testing without a calendar

`ISLA_DEV=1` loads `isladevcal fill` / `clear` (the gestures mock's agenda)
and `isladevmeet phase <name>` (each live phase; pass `phase -- wait`, since
`qs ipc` reads a bare `wait` as its own command). Both fill this singleton
with a logging backend; see `shell/dev/`. The calendar's own data without
Google: `ISLA_CALENDAR_FAKE=1` (the helper's fake mode,
`packages/isla-calendar/PROTOCOL.md`).
