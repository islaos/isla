# isla-calendar protocol

JSON lines over stdio, like isla-files. The island (`shell/apps/calendar`)
writes one request per line to the helper's stdin; the helper writes replies
and events, one per line, to stdout. Logs go to stderr. Times are Unix
milliseconds (`start`, `end`, `at`); all-day events start and end at local
midnight (end exclusive), with `allDay: true`.

```
request  {"id": 7, "cmd": "window", "from": 1791000000000, "to": 1796000000000}
reply    {"id": 7, "ok": true, "result": {...}}
error    {"id": 7, "ok": false, "error": "reauth", "message": "..."}
event    {"event": "snapshot", "account": "account_1780000000_1", ...}
```

Replies can arrive in any order. At start the helper emits
`{"event": "ready", "version": "0.1.0", "fake": false}`.

Error codes (`error`): `reauth` (GOA needs a new sign in, or 401 after a
fresh token), `blocked` (403 `admin_policy_enforced`, or GOA cannot sign
in), `apiDisabled` (403 `accessNotConfigured`: the Calendar API is off in
GNOME's Google project), `offline` (no network), `notFound`, `conflict`
(412/409), `readOnly`, `invalid` (bad request fields), `goa` (GOA D-Bus
failure), `http` (anything else; `message` has the status and reason).

## Data

Account (one GOA Google account, connected in Isla or not):

```
{"id": "account_1780000000_1",          // GOA account id
 "email": "voce@trabalho.example",       // PresentationIdentity
 "kind": "workspace",                     // "google" (gmail.com, googlemail.com) or "workspace"
 "calendarEnabled": true,                 // GOA CalendarDisabled == false
 "attention": false,                      // GOA AttentionNeeded
 "state": "ok",                           // ok | reauth | blocked | ics | calendarOff | apiDisabled | error
 "reason": "",                            // API reason for blocked / apiDisabled / error
 "syncedAt": 1791000000000,               // last good sync, 0 if never
 "ics": false}                            // a secret iCal address is stored for it
```

Calendar:

```
{"id": "voce@trabalho.example", "account": "account_1780000000_1",
 "name": "Trabalho",                      // summaryOverride || summary
 "color": "#4986e7",                      // calendarList backgroundColor
 "accessRole": "owner",                   // owner | writer | reader | freeBusyReader
 "primary": true, "selected": true,       // Google's own checkbox
 "defaultReminders": [{"method": "popup", "minutes": 10}]}
```

Event (field names follow the Calendar API where they exist):

```
{"id": "daily_20261006", "recurringEventId": "daily", "iCalUID": "...",
 "calendar": "voce@trabalho.example", "account": "account_1780000000_1",
 "title": "Daily · Produto",           // summary
 "start": 1791291600000, "end": 1791292500000, "allDay": false,
 "status": "confirmed",                   // confirmed | tentative | cancelled
 "transparency": "opaque", "eventType": "default",   // focusTime, outOfOffice, ...
 "location": "", "room": "Sala Ipanema, 4º andar",  // room: resource attendee name
 "description": "", "htmlLink": "https://www.google.com/calendar/event?eid=...",
 "meet": {"uri": "https://meet.google.com/xkp-qwrt-tyu", "code": "xkp-qwrt-tyu",
          "source": "conferenceData"},   // or "location" / "description" (URL scan); null if none
 "organizer": {"email": "...", "displayName": "Camila Duarte", "self": false},
 "attendees": [{"email": "...", "displayName": "...", "responseStatus": "accepted",
                "organizer": true, "self": false, "optional": false,
                "comment": "..."}],      // resources left out; comment (the note with the answer) only when set
 "myResponse": "accepted",               // the self attendee's responseStatus; "accepted" when I organize or there are no attendees
 "reminders": {"useDefault": false, "overrides": [{"method": "popup", "minutes": 10}]},
 "recurrence": ["RRULE:FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR"],  // the series' rules (from the master)
 "recurrenceText": "Weekdays",            // English: "Weekdays", "Every Tuesday", "Tuesday and Thursday", "Daily", "Monthly on day 6"...
 "readOnly": false}                       // reader calendar, ICS, or an event I cannot edit
```

Cancelled instances are left out. Declined events are kept
(`myResponse: "declined"`); the island decides what to show.

## Requests

| cmd | args | result |
|---|---|---|
| `accounts` | | `{"accounts": [Account]}` every GOA Google account (re-reads GOA) |
| `openPanel` | `account` (optional GOA id) | `{}`; spawns `gnome-control-center online-accounts [id]` detached with `XDG_CURRENT_DESKTOP=GNOME` (the panel refuses to run otherwise) |
| `setAccounts` | `on` ([GOA id]) | `{}`; the accounts to sync (Isla's choice, kept in state.json); the new ones send their disk cache (`snapshot`) and sync now, the rest are forgotten; `accountsChanged` follows with the states known now |
| `calendars` | `account` | `{"calendars": [Calendar]}` from cache, refreshed in the background |
| `window` | `from`, `to` | `{"events": [Event]}` every cached event of the on accounts in the range; widens the synced window if needed (`snapshot` follows) |
| `refresh` | | `{}`; syncs every on account now |
| `poll` | `seconds` | `{}`; the sync period (120 while the island is on screen, 300 idle; default 300) |
| `search` | `q`, `from`, `to` | `{"events": [Event]}` remote `events.list?q=` over the on accounts' calendars (the island searches its cache first) |
| `rsvp` | `account`, `calendar`, `event`, `response`, `comment` (optional) | `{"event": Event}`; `events.patch` of the self attendee (`responseStatus`, `comment`), `sendUpdates=all` |
| `create` | `account`, `calendar`, `draft`, `meet` (bool), `notify` (bool) | `{"event": Event}`; `events.insert`, `conferenceDataVersion=1` and `conferenceData.createRequest {requestId, conferenceSolutionKey.type: "hangoutsMeet"}` when `meet` |
| `update` | `account`, `calendar`, `event`, `draft`, `scope`, `notify`, `meet` (optional bool: add or remove the Meet link) | `{"event": Event}`; scope `instance` patches the instance, `all` patches the master (`recurringEventId`), `following` ends the series before this instance (`UNTIL` on the master's RRULE) and inserts a new series from it |
| `move` | `account`, `calendar` (source), `event`, `destination` (calendar id of the same account) | `{"event": Event}`; `events.move` (the id stays; an instance moves its whole series) |
| `remove` | `account`, `calendar`, `event`, `scope`, `notify` | `{"undo": "token"}`; `events.delete` (`sendUpdates`); `following` sets `UNTIL` like `update`; an invite I did not organize is answered `declined` instead |
| `restore` | `undo` | `{"event": Event}`; re-inserts a deleted event with `events.import` (same `iCalUID`), confirms a cancelled series instance again (`status: confirmed`), restores the master's old rules (`following`), or gives a declined invite its old answer |
| `ics` | `account`, `url` | `{"count": n}`; validates the address (`https://calendar.google.com/calendar/ical/<id>/private-<hex>/basic.ics`), fetches it, stores it in the keyring (`secret-tool`, attribute `isla-calendar=<email>`), and puts the account in state `ics` |
| `icsClear` | `account` | `{}`; forgets the address, back to the API |
| `view` | `accounts` ([{`id`, `calendars`: [id]}]), `complete` (bool) | `{}`; what the island shows: its shown accounts in its order, each with its shown calendars, and whether its data is all there (accounts, calendars, each syncing account's first snapshot; see "View"); a `view` event follows |
| `clock` | `offset` (ms) | `{}`; the island's dev clock offset (`Clock.offset`, 0 in normal runs), added to the helper's clock for the view |
| `live` | `op`, its fields | `{}`; an action on the live meeting's activity (see "View"); a `live` event follows when it changes |

`draft` (create and update; on update only the given fields change):

```
{"title": "...", "start": ms, "end": ms, "allDay": false,
 "location": "", "description": "",
 "attendees": ["a@b.example"],            // emails; the helper keeps responseStatus of known ones
 "reminders": [10],                        // popup minutes; [] none; null = calendar default
 "recurrence": ["RRULE:..."] }             // [] none; omitted = unchanged
```

`notify` maps to `sendUpdates=all` (true) or `none` (false).

## Events

| event | fields | when |
|---|---|---|
| `ready` | `version`, `fake` | start |
| `accountsChanged` | `accounts` ([Account]) | GOA `InterfacesAdded` / `InterfacesRemoved` / `PropertiesChanged` (an account added, removed, Calendar switched, AttentionNeeded), or a state change |
| `calendars` | `account`, `calendars` | after a sync that changed them |
| `snapshot` | `account`, `from`, `to`, `events` | after each sync of an account: its whole cached window, replacing the last one |
| `synced` | `account`, `at` | a sync ended well |
| `invite` | `invite` (Event; not `event`, which names the message) | an event with my `myResponse == "needsAction"` that the cache did not have before (not on the first sync of an account) |
| `offline` | `since` (ms of the last good sync) | the network failed; data stays from the cache |
| `online` | | the network is back |
| `view` | `rev`, `events` ([key]), `overlaps` ([[i, [j]]]), `days` ([[day, [i]]]), `agenda` | the shown events changed (a snapshot, a write's reply, a `view` request) |
| `agenda` | `rev`, `today`, `tomorrow`, `next` | the day turned or the next event ended; drop it unless `rev` is the last `view`'s |
| `live` | `meeting`, `joinable` | the live meeting changed (a phase boundary, an action, the data) |

## View

The helper derives what the island would otherwise compute on its GUI
thread, from its own copy of the island's events: every `snapshot` it
sends replaces an account's, every successful `rsvp`, `create`,
`update`, `move` and `restore` reply patches its `event` in (out of the
account's list, then appended, like the island), and a successful
`remove` drops what the island drops (the event, or with scope
`following` / `all` the shown instances of its series from it on / all),
in the order the lines go out. The shown events are those of the `view`
request's accounts that have had a snapshot, on their shown calendars,
not cancelled, in the island's order (accounts, then each snapshot's).

A key is `account`, `calendar` and `id` joined by `\n`. Times follow
the island's JavaScript Date (Qt 6.11's V4: local day, `setHours`,
`setDate`, DST gaps and folds alike).

- `events`: the shown events sorted like the island always sorted them:
  local day of the start, all day first, start, then title by the
  locale's collation (ICU root); events that tie on all of these go by
  key. Every sort here is stable over this order.
- `overlaps`: for each event index (ascending) with some, the indices of
  the events it overlaps, in start order: timed, not long (8 h or more),
  not focus time, not declined; an earlier event overlaps a later one
  when the later starts before the earlier ends.
- `days`: for each local day some event overlaps, ascending, its start
  (ms of local midnight, as `setHours(0, 0, 0, 0)` gives) and the indices
  of the events overlapping it (`start < next midnight`, `end > midnight`),
  all day first, then by start, ties in `events`' order. Only the days of
  the shown snapshots' windows (`from` to `to`, a day either side) are
  listed, so an event ending decades out costs no more than the window.
  The island reads a day's or a range's events from it instead of
  scanning every event.
- `agenda`: indices into `events`. `today` and `tomorrow`: the events
  overlapping the local day of the clock's minute and the next one, all
  day first, then by start. `next`: the earliest starting event not ended
  that is timed, not long and not declined (the first of equals), or null.
- `live`: `meeting` is the live meeting of `docs/calendar-provider.md`
  with keys for events (`event`, `options` [two keys], `switchTo`
  {`event`, `at`}), and `joinedAt`, `endedAt`, `phase`; or null.
  `joinable` is the key of the meeting Join now would take when nothing
  is in a call (the first live candidate), or null.

The phases (calendar-final SPEC 6) run on whatever the copy holds. Until
the island's data is complete (the last `view` request's `complete`: its
accounts known, each connected account that syncs or has a disk cache
with its snapshot and calendars; the helper sent every snapshot the
island had before it, so it has them too), a joined call whose event is
missing is held (shown as no meeting) instead of ended, and nothing is
kept, so a call in progress survives a restart. They are computed at the next boundary
only: a phase change of an eligible meeting (T-10, T-2, T0, T+3, T+10,
its end), the arrival's 5 s, the ended note's 4 s, a fold's end, the
joined call's end, the day turning, the next event's end. The wait is a
wall clock timer (CLOCK_REALTIME, absolute, cancelled when the clock is
set), so a deadline passed during a suspend fires at the resume and a
clock jump looks again at once; logind's `PrepareForSleep(false)` on the
system bus wakes it too. The activity's state lives here and is kept in
`$XDG_STATE_HOME/isla/calendar/live.json` (written whole on a change,
through a temporary file), so a helper restart does not bring back a
dismissed or snoozed meeting; marks older than yesterday are pruned, and
a file older than that is ignored. Fake mode keeps nothing, unless
`ISLA_CALENDAR_FAKE_KEEP=1` (a restart test; the file then sits under the
sandbox's own `XDG_STATE_HOME`).

`live` ops (`event` is an event id, `at` and `until` ms on the island's
clock):

| op | fields | does |
|---|---|---|
| `joined` | `event`, `at` | a call opened: in the call, the fold and ended note cleared |
| `fold` | `event`, `until` | a snooze or "N min late": the meeting stays compact until then |
| `decline` | `event` | the meeting leaves the island (the reply is the island's `rsvp`) |
| `dismiss` | `event` | the same, no reply; its fold cleared |
| `leave` | `at` | the call ended: the ended note for 4 s; nothing when not in a call |
| `switch` | | the call ends without the note (a `joined` follows) |
| `choose` | `a`, `b`, `pick` | the overlap choice between the shown `a` and `b`: `later`, `both` (the switch plan), or the id kept (the other is declined) |
| `dnd` | `on` | Do Not Disturb: count only, no arrival and no waiting room |

## Sync

On `setAccounts`, on `refresh`, every `poll` seconds, and right after a
write. Per calendar, `events.list` with `singleEvents=true`, `timeMin`,
`timeMax` and `showDeleted=false` for the first fetch of a window (no
`orderBy`: Google leaves `nextSyncToken` out when it is set; the helper
sorts by start itself); then `syncToken` (HTTP 410 drops the token and
fetches the window again). Window: 7 days back to 60 days ahead, widened by
`window`. The access token comes from GOA
(`org.gnome.OnlineAccounts.OAuth2Based.GetAccessToken` on
`/org/gnome/OnlineAccounts/Accounts/<id>`, `(s access_token, i expires_in)`)
and is kept in memory until 60 s before it expires; a 401 asks GOA once
more (`EnsureCredentials`), then the account goes to `reauth`.

Cache: `$XDG_CACHE_HOME/isla/calendar/<account id>.json` (calendars,
events of the window, sync tokens, `syncedAt`), written after each sync,
read at start so the island has data before the network answers.

## Limits

- `apiDisabled`: when Google answers 403 `accessNotConfigured` (the
  Calendar REST API is off in GNOME's Google project), the account stays in
  that state with Google's reason. The CalDAV fallback of calendar-final
  SPEC 8.2 is not implemented; the ICS address (`ics`) is the way to still
  read such an account.
- Accounts are judged as soon as GOA lists them: the helper asks GOA for a
  token (no network), so an account without credentials is `reauth` even
  before GOA sets `AttentionNeeded` (it only does after a failed try).
- `restore` keeps undo tokens in memory: they do not survive a restart.

## Fake mode

`ISLA_CALENDAR_FAKE=1` runs with no D-Bus and no network, from a fixture
(`ISLA_CALENDAR_FIXTURE`, default the packaged `fixtures/mock.json`, built
from the calendar-final mock's `data.js`). Fixture events carry `startMin`
and `endMin` (minutes from the fixture's `base` date at 00:00 local) instead
of `start` and `end`; the helper puts `base` at `ISLA_CALENDAR_BASE`
(`YYYY-MM-DD`), default today. Accounts are the fixture's two ("Pessoal",
"Trabalho"), in state `ok` unless the fixture gives one (`state`,
`syncedAt`: reported as 0 until `setAccounts` turns the account on, which
reads that "disk cache" and, when it synced before, sends its snapshot
whatever its state, then `accountsChanged`, all before its reply, like
the real helper; a top-level
`offline: true` starts with no sync succeeding); writes change the in-memory data and answer like the API
would (a created event with `meet` gets a made-up code). The clock is the
process clock, so a scene runner fakes time with libfaketime.

Extra requests, fake mode only:

| cmd | args | does |
|---|---|---|
| `fakeState` | `account`, `state` (`ok reauth blocked ics calendarOff`) | sets the account's state and emits `accountsChanged` (and drops its snapshot for `blocked`) |
| `fakeOffline` | `on` (bool), `since` (ms, optional) | emits `offline` / `online` |
| `fakeGoa` | `accounts` ([GOA id], subset of the fixture's) | which accounts GOA "has" (`[]` = none), then `accountsChanged` |
| `fakeInvite` | | adds the fixture's `invite` event and emits `invite` and a `snapshot` |
| `fakeDelay` | `ms` | delays every following reply and snapshot (first sync skeletons) |
