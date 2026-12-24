# Compose

Creating, editing and deleting calendar events: quick add, the full form and their sheets.

A draft is built from a sentence (`quick/`) or from the form (`draft/`), and goes to `CalendarStore` to be written. Editing a series or an event with guests asks first, for the scope or whether to notify them.

<!-- pages:start -->

## Modules

- [`form/`](form/README.md): The rows, menus and fields of the full event form.

## Small folders

- `draft/`: The form's draft: its state, its repeat rules and what is sent to the store.
- `kit/`: Chips, fields, menus, sheet card, switch and buttons of the compose screens.
- `quick/`: Quick add's sentence box, parser, chips and footer.
- `sheets/`: Rows of the delete and save sheets: the event card, the scope list and Notify guests.

## Files

- `AccountCalendarPicker.qml`: The "Account and calendar" menu (popover "picker", 288, Desk style): writable calendars grouped by account, unusable accounts disabled with the reason, a foot naming the read-only ones.
- `DeleteSheet.qml`: The delete sheet: "Delete "<title>"?", where it leaves (or the invite's "replies No"), the event card, the scope for a series, Notify guests, then the Undo toast.
- `EventForm.qml`: The full event form in the app's right pane (create and edit): the rows, Cancel and Save (Ctrl+Enter), its menus, and the scope or notify sheet on an edit.
- `QuickAdd.qml`: Quick add, the floating card under the day heads (520, radius 24): a sentence parsed live into chips, an overlap warning, More options and Add (Enter, or a shake when the day or time is missing).
- `RecurringScopeSheet.qml`: Saving an edit with guests or a series: "Change recurring event" (scope radios, Notify guests) or the small "Notify guests?" sheet.
- `deleting.js`: Deleting an event from the view: at once with an Undo toast, or through the sheet when guests or a series are involved.
- `glyphs.js`: Material Design Nerd Font glyphs the detail pane and the compose parts draw (nf-md names in comments).
- `targets.js`: Where a new event can go: the default calendar, the account and calendar picker's rows, and the conflict line's text.

<!-- pages:end -->
