# isla-calendar

The Rust process behind the calendar: accounts, Google Calendar, sync and cache.

It reads one JSON request per line from stdin and writes replies and events to stdout. `main.rs` offers each request to the modules in turn until one takes it. GNOME Online Accounts holds the sign in and hands out access tokens. A sync worker keeps a cache of each account and sends snapshots, and writes go to the Google Calendar API. With `ISLA_CALENDAR_FAKE=1` a fixture answers instead.

- Requests and events: [`PROTOCOL.md`](PROTOCOL.md)
- The screens: [`shell/apps/calendar`](../../shell/apps/calendar/README.md)
- Sign in and fake data: [`docs/calendar.md`](../../docs/calendar.md)

<!-- pages:start -->

## Modules

- [`src/view/`](src/view/README.md): The calendar data derived from the synced events: merged lists, the agenda and the live meeting.

## Small folders

- `fixtures/`: `mock.json`, the data fake mode answers from.
- `src/fake/`: Fake mode (PROTOCOL.md, "Fake mode"): answers every request from a fixture, with no D-Bus and no network.
- `src/feed/`: The view-only fallback (calendar-final SPEC 8.5): an account read from its secret iCal address (`ics`, `icsClear`), kept in the keyring, fetched every 15 min with `ETag`.
- `src/goa/`: GNOME Online Accounts over the session bus: the Google accounts (ObjectManager), their access tokens (OAuth2Based) and credential checks (Account.EnsureCredentials).
- `src/google/`: Google Calendar API v3 client: bearer tokens from a `TokenSource`, one retry after a 401 (`EnsureCredentials` first), backoff on rate limits, and errors mapped to PROTOCOL.md codes.
- `src/ics/`: ICS (iCalendar) parsing for the view-only fallback (calendar-final SPEC 8.5): VEVENT, RRULE, EXDATE, RECURRENCE-ID, X-GOOGLE-CONFERENCE.
- `src/model/`: `draft.rs`, the event draft that `create` and `update` send.
- `src/sync/`: Real mode's shared state: GOA's accounts, the ones Isla syncs, their caches and states, the window and the network state; and its start (Google client, GOA watch, sync worker).
- `src/writes/`: Real mode's writes: `rsvp`, `create`, `update`, `move`, `remove`, `restore` (PROTOCOL.md, "Requests").

## Files

- `default.nix`: isla-calendar: the calendar helper of the Isla island shell (shell/apps/calendar): Google Calendar through GNOME Online Accounts' tokens.
- `src/main.rs`: isla-calendar: the calendar helper of the Isla island shell.
- `src/model.rs`: The data the helper reports (PROTOCOL.md, "Data"): accounts, calendars and events, serialized with the protocol's camelCase field names.
- `src/panel.rs`: `openPanel`: GNOME's Online Accounts panel, detached, optionally on one account.
- `src/proto.rs`: The wire: one JSON object per line on stdout, shared by every thread.

<!-- pages:end -->
