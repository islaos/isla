// The Agenda list's now line: a danger rule with a dot at its start.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.state

// 2 px from 6 px left of the inset to 8 px short of the end, an 8 px dot
// centred on its start, 4 px above and below.
Item {
    id: root

    property real inset: 60

    implicitHeight: 10

    Rectangle {
        x: root.inset - 6
        y: 4
        width: parent.width - x - 8
        height: 2
        color: Theme.danger
    }
    Rectangle {
        x: root.inset - 10
        y: 1
        width: 8
        height: 8
        radius: 4
        color: Theme.danger
    }
}
