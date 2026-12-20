# Calendar

The calendar in the island: the glance in the pill and in the hub, the card
it opens into, the app (week, agenda, month), an event's detail, quick add,
the event form, the recurring scope sheet, delete with undo, the event's
right click menu, and the meeting cards (reminder, waiting, call).

## Stories

| Title | Stories |
|---|---|
| `Apps/Calendar/Glance` | Pill, Pill now, Hub tile, Card, Join soon, Loading, Empty, Offline |
| `Apps/Calendar/App` | Week, Agenda, Month, Detail, Detail soon, Search, Search nothing, Event menu, Empty, Empty agenda, Loading, Offline, Signed out |
| `Apps/Calendar/Compose` | Quick add empty, Quick add, Quick add clash, Form create, Form edit, Form no title, Delete undo, Recurring scope |
| `Apps/Calendar/Meeting` | Reminder, Waiting, Waiting muted, Call, Call sharing |
| `Apps/Calendar/Flows` | Create event, Join call, Delete undo, Interactive |

`Interactive` keys: `N` new, `T` today, `1` `2` `3` agenda, week, month,
`E` edit, `Delete` delete, `J` join (with an event selected), `Esc` closes
one layer at a time. Double click on the week makes a 30 minute event at
that slot. Right click an event for its menu.

## Layout

```
calendar/
  CalendarStory.jsx   the stage: the island in each view, the toast and the menu over it
  calendar-act.js     every action as a history step
  calendar-keys.js    the keyboard
  data/               seed events (fictional), time helpers, state and island sizes
  parts/              small pieces shared here (kit candidates, see below)
  glance/             the pill glance, the card and its rows
  app/                the app frame, toolbar, the three views, status line, detail/
  compose/            quick add, the form, the scope sheet, the overlay layer
  live/               the reminder banner, the waiting card, the call card
  stories/            the stories
```

## Spec

Sources are `shell/` paths. "calendar-final" is the approved mock
(`mocks/calendar-final/SPEC.md`). "Proposed" is new here.

### Island sizes

| What | Value | Source |
|---|---|---|
| App | 1040 x 680, radius 28 | `apps/calendar/CalendarView.qml:25`, `:26`, `:52` |
| Card | 420 wide, radius 34, pad 16 12 12, header 50 | calendar-final |
| Waiting card | 420 x 274 (rows 46, 28, 40, 36, 36, gap 14, pad 16) | proposed |
| Call card | 420 x 184 (head 40, faces 36, controls 44, gap 16) | proposed |
| Reminder | 404 x 56, radius 26 (the notification pill) | `pill.spec.json` |
| Glance | 32 high, pad 14 / 16, dot 8, title at most 220, 13 px | `glances/calendar/CalendarGlance.qml`, proposed widths |

Each size change rides the pill's springs (`pill.spec.json`, growing and
shrinking).

### App

| What | Value | Source |
|---|---|---|
| Padding | 16 | calendar-final |
| Toolbar | 40 high at y 12; search 200 | `view/toolbar/Toolbar.qml:16`; search proposed (180 + 10 today, `:80`) |
| Body | y 58, 592 high | proposed |
| Status line | 30 high at y 650 | `view/StatusLine.qml:52` |
| Detail pane | 340 wide, radius 20, gap 12, slides on `motion.slide` (0.36, 0.8) | width `view/SidePane.qml:40`; spring proposed (300 ms tween today, `:20`) |
| Mode crossfade | in 220 ms, out 120 ms, rise 6 | proposed |
| Sections in | toolbar 120, body 170, status 220 ms after the grow | proposed, same as the hub's section delays |
| Week grid | 08:00 to 21:00, 40 per hour, gutter 44, day head 38, all day 28 | gutter `view/week/WeekGrid.qml:18` |
| Week block | radius 8, bar 3, title 12 / 15, time from 36 high, one line under 26, past at 0.5 | radius `view/week/WeekBlock.qml:26`, bar `:53` |
| Now line | 2 stroke, 8 dot | `view/week/WeekColumn.qml:61`, `:67` |
| Month | 6 weeks, head 24 to 28, items 18, at most 3, radius 5, dot 6 | `view/month/MonthGrid.qml:15`, `:44`, `view/month/MonthItem.qml:19`, `:41` |
| Agenda row | 46 high, radius 12, time 64, bar 4 x 28 | `view/rows/EventRow.qml:30` (radius 14 today), proposed rest |
| Toast | kit Toast; dwell 2.6 s, 5.6 s with Undo | `view/AppToast.qml:99`, kit `toastSpec` |

### Compose

| What | Value | Source |
|---|---|---|
| Quick add | 520 wide, radius 24, pad 12, field 48, chips 26 | proposed (`compose/QuickAdd.qml` field 38, `:202`) |
| Conflict line | 32 high, radius 12, `warningTint` | proposed (`compose/quick/ConflictBox.qml`) |
| Event form | 560 wide, radius 24, pad 16, label column 92, rows 36, gap 10 | proposed (`compose/EventForm.qml:208`) |
| Scope sheet | 380 wide, radius 24, rows 40 radius 12, radio 18 | proposed (`compose/RecurringScopeSheet.qml`) |
| Overlay in | focus returns to the view when it closes; scrim plus the dialog from scale 0.96 at its top centre, `motion.overlayIn` (0.3, 0.86) | proposed |

### Glance card rows

| What | Value | Source |
|---|---|---|
| Row | 40 high, radius 14, time 40, bar 4 x 20 | `glances/calendar/card/list/AgendaRow.qml:38`, `:47`, `:21`, `:84` |
| Past rows | 0.42 | calendar-final |
| Join | 28 high, from 10 minutes before | calendar-final |

Numbers worth diffing are in `calendar.spec.json`.

## Changes from today's Isla

- **Week titles wrap.** Blocks show as many title lines as fit and the time
  only when there is room, instead of truncating to one line. A short block
  reads "09:30 Title" on one line. A block narrower than 110 px (a crowded
  lane, or the week squeezed by the open detail pane) gives the line to the
  title and drops the time; the full text is in the tooltip and the label.
  Long names stay legible on a 7 column grid.
- **Free time is dashed, past events fade.** Busy state and time now read
  without opening the event.
- **The detail pane slides on a spring.** The 300 ms tween becomes
  `motion.slide`, interruptible, so selecting another event mid slide never
  jumps.
- **Quick add clears the day heads.** It opens at y 132 (below the heads and
  the all day row), so the badge for today stays visible while you type.
- **Quick add shows what it understood.** Day, time, place and calendar
  appear as chips while you type, and an overlap shows as a warning line
  before you add, not after.
- **The form saves with Ctrl+Enter** and says inline when the title is
  missing, instead of a disabled button with no reason.
- **Delete is undoable.** A toast with Undo for 5.6 s replaces the confirm
  sheet for single events; recurring events still ask for the scope first,
  with radio rows and one destructive button.
- **A right click menu on events** (there is none today): open, join, copy
  link, answer as checked rows, edit, duplicate, move to calendar, delete.
- **Keyboard.** `E` edits and `J` joins the selected event; `Esc` closes one
  layer at a time (quick add or dialog, detail pane, search, menu); the status line shows the keys for the current state.
- **Detail pane fits.** Join and the link no longer clip at the pane's edge;
  the link shortens with an ellipsis instead.
- **Meeting cards.** The island becomes a waiting card ten minutes before a
  call (who is coming, the link, the microphone and camera you join with)
  and a call card during it, with a red Leave capsule that is never next to
  a neutral button of the same shape.
- **Empty and loading states.** A signed out app shows one clear action
  (Add account); an empty week is a floating note over the grid, so the
  week's shape stays; loading breathes placeholders where events usually
  sit instead of a spinner.

## Kit candidates (in `parts/`)

- `Chip` (26 high capsule with a tone dot or glyph): also wanted by Files.
- `KeyHints` (key caps with their labels): every app's status line.
- `Press` (the shared press feedback on a tile or capsule).
- `Pulse` (a breathing ring on story time).
- `DayTile`, `NowLine`: calendar only for now.
- `IslandStage` (the island at a fixed stage width, with an overlay on its
  body): any app story.
