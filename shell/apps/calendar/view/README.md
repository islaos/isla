# Calendar views

The calendar app's frame and its screens: toolbar, Agenda, Week, Month, search, side pane, overlays and keys.

Start at `AppFrame`. What is on screen lives in the `ViewState` passed down from `CalendarView`: change it through its functions, not in a part. The side pane hosts the event detail, the form and the accounts panel, which live in sibling folders.

<!-- pages:start -->

## Small folders

- `agenda/`: Agenda mode: the list of days, its headers, the now line and its refresh.
- `jump/`: The "Go to" popover: small month, date field and its parser.
- `kit/`: Buttons, key hints, empty states, the event menu and other small parts of the app.
- `lib/`: View state logic: modes and days, layers and Esc, search, open requests and the status text.
- `month/`: Month mode: the grid, its cells and their items.
- `overlay/`: Where popovers and sheets are placed.
- `rows/`: The event row of the app's lists.
- `search/`: The search results list and its match marks.
- `toolbar/`: The toolbar: navigation, date chip, search field, mode switch, calendars and refresh.
- `week/`: Week mode: day columns, hour lines, event blocks, the all day band and their layout.

## Files

- `AppFrame.qml`: The app's frame: the toolbar, the body 8 px under it (main column and right pane, 12 apart) and the status line at the foot.
- `AppOverlays.qml`: The app's overlays, innermost last: the quick add layer, popovers, sheets over a dim layer, the toast.
- `AppToast.qml`: The app's toast (Files' Toast): 36 high, radius 18, 54 from the foot; 2.6 s, or 5 s with an action such as Undo.
- `MainColumn.qml`: The app's main column: the mode in view (agenda, week, month), search results, the first-sync skeleton or the signed-out state.
- `QuickLayer.qml`: Quick add over the app: a dim layer and the card 132 from the top (under the day heads), springing in from 0.96 at its top centre.
- `SidePane.qml`: The right pane (340, a raised card of radius 20, padding 10, 12 from the grid): event details, the form or accounts; opens 0 to 340 on the slide spring (motion.slide), over the month it slides in.
- `StatusLine.qml`: The app's 30 px status line: sync state (synced, offline, an account problem with its fix, syncing, signed out) and key hints.
- `ViewKeys.qml`: The app's keyboard: Esc layering, 1/2/3 modes, arrows, T, G, / or Ctrl+F, Ctrl+R, Ctrl+D, N, E, Del, J, then the mode's own keys.
- `calendar-days.js`: Day math and labels the calendar app's views share, through the system locale (Qt.locale()): weeks, month grids, headers, ranges.

<!-- pages:end -->
