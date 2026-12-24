# Calendar store

The parts of `CalendarStore`: the helper process, the model of its data, the writes and the account actions.

- Events from the helper go to `CalendarModel`, which rebuilds `accounts`, `calendars` and `events` once per change. The helper derives the order, the overlaps, today and tomorrow and the live meeting; do not compute them again in QML.
- A write shows as soon as the helper answers, before the next sync. In demo mode the shapes on screen are invented, so every write is refused.

Views use `CalendarStore` itself, one folder up, not these parts.

- The messages and the derived view: [`PROTOCOL.md`](../../../../packages/isla-calendar/PROTOCOL.md)
- The event shape: [`docs/calendar-provider.md`](../../../../docs/calendar-provider.md)

<!-- pages:start -->

## Small folders

- `dev/`: Dev hooks for the fake helper: raw requests and a fresh world.
- `lib/`: Pure functions: the island's shapes, queries, demo mode's inventions and write helpers.
- `model/`: Folds the helper's events into the model and rebuilds its shapes.

## Files

- `CalendarAccounts.qml`: The store's account actions: GOA panel and scan, connect, default, hide, calendar visibility and colour, account marks, ICS.
- `CalendarDerived.qml`: What the helper derives from the shown events (PROTOCOL.md, "View"): their order and overlaps, each day's events, today, tomorrow, the next one and the live meeting.
- `CalendarEdits.qml`: The store's edits to an existing event: update by scope, move to another calendar, remove by scope.
- `CalendarFeed.qml`: Tells the helper what its derived view needs from the island: the shown accounts and calendars, the dev clock offset and Do Not Disturb.
- `CalendarHelper.qml`: The isla-calendar helper process: routes its events to the model and, on the ready handshake, starts the poll and tells the store to feed and sync.
- `CalendarLinks.qml`: The store's way out to the browser and the clipboard: Meet with the right account, Maps, the event page, copying the link.
- `CalendarModel.qml`: The helper's data as it arrives (accounts, calendars, per-account snapshots, the derived view, offline) and the island's shapes built from it.
- `CalendarPrefs.qml`: The store's preference writes: Isla's choices in state.json (default and hidden accounts, calendar visibility, colour and account marks).
- `CalendarRefresh.qml`: The Refresh button's state: syncing from the click until the first account lands (shown 650 ms at least, 10 s at most).
- `CalendarWrites.qml`: The store's writes: RSVP, create, update, move, remove and undo through the helper, shown at once and toasted with the mock's copy.

<!-- pages:end -->
