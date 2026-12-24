# Calendar

The calendar in the island: the glance in the pill and in the hub, the card
it opens into, the app (week, agenda, month), an event's detail, quick add,
the event form, the recurring scope sheet, delete with undo, the event's
right click menu, and the meeting cards (reminder, waiting, call).

`CalendarStory.jsx` is the stage: one history that sizes the island for the view.
`calendar-act.js` turns each action into a history step. `calendar.spec.json` holds
the numbers to compare with the shell.

- [Design](DESIGN.md): stories and keys, spec tables, changes from the shell.

<!-- pages:start -->

## Small folders

- `app/`: The calendar app: toolbar, week, agenda and month views, and the event detail.
- `compose/`: Quick add, the event form and the repeating event scope sheet.
- `data/`: The fictional events, time helpers and the stories' state.
- `glance/`: The glance in the pill and the card of today.
- `live/`: The reminder banner, the waiting card and the call card.
- `parts/`: Small pieces shared with other areas: chips, key hints, the island stage.
- `stories/`: The Calendar stories.

## Files

- `CalendarStory.jsx`: The story wrapper every Calendar screen shares: one history over calBase, the island sized for the view (glance, card, app, meeting, reminder), each view revealed in story time, the event menu, the toast and the keyboard.
- `calendar-act.js`: The Calendar Interactive story's handlers over `send`: selecting and opening events, the views, quick add and the form, delete with Undo, the right click menu, the meeting cards and the keyboard.
- `calendar-keys.js`: The Calendar app's keyboard: N new, T today, 1 2 3 the views, E edit, Delete delete, J join and Escape closing one layer at a time.

<!-- pages:end -->
