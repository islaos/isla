pragma ComponentBehavior: Bound

// One calendar of an account: its row and, when its colour is being picked, the colour picker below it.
import QtQuick

Column {
    id: entry

    required property var account
    required property var calendar
    property bool picking: false

    signal toggle
    signal pick
    signal recolor(string color)

    CalendarRow {
        width: parent.width
        calendar: entry.calendar
        on: entry.calendar.visible && !entry.account.hidden
        readOnly: entry.calendar.readOnly || entry.account.state === "ics"
        picking: entry.picking
        onToggle: entry.toggle()
        onPick: entry.pick()
    }
    Item {
        width: parent.width
        visible: entry.picking
        implicitHeight: visible ? picker.implicitHeight + 8 : 0

        ColorPicker {
            id: picker

            x: 32
            y: 2
            width: parent.width - 36
            calendar: entry.calendar
            onPicked: c => entry.recolor(c)
        }
    }
}
