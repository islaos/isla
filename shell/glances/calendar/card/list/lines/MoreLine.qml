// The Agenda list's fold line: "N earlier" or "+N later", which unfolds on a click.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.state

// 24 tall, text at the inset, 12 px faint (ink on hover).
Item {
    id: root

    property var line: ({})
    property real inset: 60

    signal unfolded(string which)

    implicitHeight: Math.max(24, more.implicitHeight + 8)

    CalText {
        id: more

        x: root.inset
        anchors.verticalCenter: parent.verticalCenter
        size: 12
        color: hover.containsMouse ? Theme.ink : Theme.inkFaint
        text: {
            const n = root.line.count ?? 0;
            if (root.line.which === "past")
                return qsTrId("glances.moreLine.nEarlier", n);
            return root.line.which === "later" ? qsTrId("glances.moreLine.nLater", n) : qsTrId("glances.moreLine.nTomorrow", n);
        }
    }
    MouseArea {
        id: hover

        width: more.x + more.implicitWidth + 10
        height: parent.height
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.unfolded(root.line.which)
    }
}
