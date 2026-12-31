pragma ComponentBehavior: Bound
// The event form's popovers: the mini month, the 15 min time list (lengths for the end), the reminder and the repeat menus.
import QtQuick
import qs.apps.calendar.compose.kit
import qs.apps.calendar.compose.form.month
import "../../core/dates.js" as Dates
import "form-rows.js" as Rows

Item {
    id: menus

    required property var form
    readonly property var f: form.f
    property alias datePop: datePop
    property alias timePop: timePop
    property alias reminderPop: reminderPop
    property alias repeatPop: repeatPop

    Connections {
        target: menus.form.view

        function onDraftChanged() {
            const d = menus.form.view.draft;
            if (d && d.calendarId && d.calendarId !== menus.form.f.calendarId)
                menus.form.set("calendarId", d.calendarId);
        }
    }

    function timeRows(which) {
        return Rows.timeRows(form, which);
    }
    function reminderRows() {
        return Rows.reminderRows(form);
    }
    function repeatRows() {
        return Rows.repeatRows(form);
    }
    // Keys of the time field while its list is open (the field keeps the
    // keyboard): Up, Down and Return move and pick, Esc closes only the list.
    function timeKey(event) {
        if (!timePop.shown)
            return false;
        if (event.key === Qt.Key_Escape) {
            timePop.close();
            return true;
        }
        return timeMenu.handleKey(event);
    }
    // A real edit in the time field drops the lit row, so Return commits the typed time.
    function timeEdited() {
        timeMenu.current = -1;
    }

    PanePopover {
        id: datePop

        view: menus.form.view
        name: "date" // i18n: not text

        MiniMonth {
            value: menus.f.day
            onPicked: day => {
                menus.form.set("day", Dates.dayStart(day));
                datePop.close();
            }
        }
    }
    PanePopover {
        id: timePop

        view: menus.form.view
        name: "time" // i18n: not text
        grabsFocus: false

        PickMenu {
            id: timeMenu

            implicitWidth: 160
            maxHeight: 232
            rows: timePop.shown ? menus.timeRows(menus.form.timeFor) : []
            onDone: {
                timePop.close();
                const field = timePop.anchor as TimeField;
                if (field)
                    field.settle();
            }
        }
    }
    PanePopover {
        id: reminderPop

        view: menus.form.view
        name: "reminder" // i18n: not text

        PickMenu {
            rows: reminderPop.shown ? menus.reminderRows() : []
            onDone: reminderPop.close()
        }
    }
    PanePopover {
        id: repeatPop

        view: menus.form.view
        name: "repeat" // i18n: not text

        PickMenu {
            rows: repeatPop.shown ? menus.repeatRows() : []
            onDone: repeatPop.close()
        }
    }
}
