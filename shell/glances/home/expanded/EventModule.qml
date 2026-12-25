// The next event module of Home expanded: its glyph, start time in accent and title.
import QtQuick
import qs.services.calendar
import qs.services.state
import qs.ui

Row {
    id: eventRow

    readonly property var next: Calendar.next

    spacing: 6

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.accent
        text: String.fromCodePoint(0xF00F6)
    }
    ModuleLabel {
        text: eventRow.next ? Qt.formatTime(eventRow.next.start, "HH:mm") : "" // i18n: not text
        bold: true
        color: Theme.accent
        font.features: {
            "tnum": 1
        }
    }
    ModuleLabel {
        text: eventRow.next ? eventRow.next.title : ""
    }
}
