// The agenda's last line: "Further ahead: G to go to a date".
import QtQuick
import qs.apps.calendar.view.kit
import qs.services.state

Item {
    implicitHeight: row.implicitHeight + 36

    Row {
        id: row

        anchors.horizontalCenter: parent.horizontalCenter
        y: 14
        spacing: 5

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: qsTrId("calendar.agendaEnd.furtherAhead")
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
        KeyCap {
            anchors.verticalCenter: parent.verticalCenter
            key: "G"
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: qsTrId("calendar.agendaEnd.toGoToADate")
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
}
