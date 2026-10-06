// The "Account and calendar" menu (popover "picker", 288, Desk style): writable calendars grouped by account, unusable accounts disabled with the reason, a foot naming the read-only ones.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.compose.kit
import "targets.js" as Targets

// Hosted by the view's overlay under the picker button (EventForm) or quick
// add's calendar chip. Reads view.draft.calendarId; a pick writes it back.
PickMenu {
    id: picker

    required property var view

    implicitWidth: 288
    rows: CalendarStore.revision >= 0 ? Targets.pickerRows(CalendarStore, view.draft ? view.draft.calendarId : "", c => {
        picker.view.draft = Object.assign({}, picker.view.draft, {
            calendarId: c.id
        });
    }) : []
    onDone: view.closePopover()
}
