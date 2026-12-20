// The 40 px Open Paseo button at the foot of the agents overview.
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.ui

// A raised pill (radius 16) with the Paseo glyph and label, lighter on hover.
Rectangle {
    id: root

    signal clicked

    height: 40
    radius: 16
    color: open.containsMouse ? Theme.raisedHigh : Theme.raised

    Row {
        anchors.centerIn: parent
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 16
            color: Theme.accent
            text: String.fromCodePoint(0xF03CC)
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            size: 13.5
            bold: true
            text: "Open Paseo"
        }
    }

    MouseArea {
        id: open

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
