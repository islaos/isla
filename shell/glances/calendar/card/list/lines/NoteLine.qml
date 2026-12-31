// The Agenda list's note line: a faint line of text at the inset ("Nothing else today").
import QtQuick
import qs.glances.calendar.widgets
import qs.services.state

// 28 tall, 12 px faint, at the inset.
Item {
    id: root

    property var line: ({})
    property real inset: 60

    implicitHeight: Math.max(28, noteText.implicitHeight + 12)

    CalText {
        id: noteText

        x: root.inset
        anchors.verticalCenter: parent.verticalCenter
        size: 12
        color: Theme.inkFaint
        text: root.line.day === "today" ? qsTrId("glances.noteLine.nothingElseToday") : qsTrId("glances.noteLine.nothingScheduled")
    }
}
