# Calendar

The calendar app, over the `isla-calendar` process.

- `CalendarStore` is the singleton every calendar view reads and acts through. It runs the helper, holds accounts, calendars and events, and sends the writes. Its queries are functions, so a binding on them also reads `revision`.
- `CalendarView` is the app on one monitor. One `ViewState` holds what is on screen: the parts read it and call its functions.
- The pill's glances do not read the store. `live/` fills the `Calendar` provider from it.

Dates and times go through `core/dates.js`, so they follow the system locale.

- How the pieces fit, sign in and fake data: [`docs/calendar.md`](../../../docs/calendar.md)
- The process behind it: [`packages/isla-calendar/PROTOCOL.md`](../../../packages/isla-calendar/PROTOCOL.md)
- What the island's glances read: [`docs/calendar-provider.md`](../../../docs/calendar-provider.md)

<!-- pages:start -->

## Modules

- [`accounts/`](accounts/README.md): The calendar's account screens: connecting a Google account, the accounts panel and the setup for a blocked account.
- [`compose/`](compose/README.md): Creating, editing and deleting calendar events: quick add, the full form and their sheets.
- [`detail/`](detail/README.md): The calendar app's pane for one event: what it is, who comes and the answer to the invite.
- [`store/`](store/README.md): The parts of `CalendarStore`: the helper process, the model of its data, the writes and the account actions.
- [`view/`](view/README.md): The calendar app's frame and its screens: toolbar, Agenda, Week, Month, search, side pane, overlays and keys.

## Small folders

- `core/`: Date and time words and day math, shared by the whole calendar.
- `live/`: Fills the island's calendar provider from the store, the live meeting included.
- `notify/`: The reminder and new invite banners, sent through notify-send.

## Files

- `CalendarStore.qml`: The calendar's data service: runs isla-calendar, keeps accounts, calendars and the merged events, answers queries and writes.
- `CalendarView.qml`: Isla's calendar app: the island grown to 1040x680 with Agenda, Week and Month, search, the detail pane, popovers, sheets and toasts.
- `CalendarWatch.qml`: What the calendar app listens to: a request in IslaState, the store's saves and revisions, and the view's layers closing (the keyboard comes back).
- `ViewFields.qml`: The fields of the calendar view state: mode, day, selection, pane, search, popover and sheet, and what derives from them.
- `ViewState.qml`: The calendar app's view state: the fields (ViewFields) and the functions that move them, shared by every part of CalendarView.

<!-- pages:end -->
