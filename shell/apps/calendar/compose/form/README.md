# Event form

The rows, menus and fields of the full event form.

`EventForm`, one folder up, owns the form and its state. The parts here draw that state and change it through the form.

<!-- pages:start -->

## Small folders

- `frame/`: The form's scroll column and foot, saving, and the dev hook for scripted scenes.
- `guests/`: The guest chips and their suggestions.
- `month/`: The small month of the date popover.
- `rows/`: The title, all day, conflict and reminder rows.

## Files

- `FormBody.qml`: The rows of the event form: title, when, conflict line, all day, account and calendar, Meet, guests, place, reminder and repeat, description.
- `FormMenus.qml`: The event form's popovers: the mini month, the 15 min time list (lengths for the end), the reminder and the repeat menus.
- `FormRow.qml`: A row of the event form: a 22 px glyph (or colour dot) column, 8 px, then the content.
- `MeetRow.qml`: The form's Google Meet row: video glyph, "Add Google Meet" and what saving does to the link, and its switch.
- `NotesBox.qml`: The form's description box: 70 px, radius 14, 13 px text, scrolls when longer.
- `PickerButton.qml`: The form's 44 px "Account and calendar" button: colour dot, calendar (and Default), "account · email", the account mark and a chevron.
- `TimeField.qml`: A typeable time chip (30 high, 46 px input): "10:05", "9h30" or "14"; focus, Up or Down open the 15 min list, Enter or leaving commits, Esc reverts.
- `WhenRow.qml`: The form's when row: the date chip (mini month), the start and end times (typeable, 15 min list), hidden times for all day.
- `form-rows.js`: The event form's menu rows: the 15 min time list, the reminder choices and the repeat choices, each row with its action on `form`.

<!-- pages:end -->
