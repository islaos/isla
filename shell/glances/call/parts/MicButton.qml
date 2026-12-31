// The live call's mic in the row: a 24 px round button, red and crossed out while muted.
import QtQuick
import qs.services.state
import qs.ui

Rectangle {
    id: mic

    property bool muted: false

    signal clicked

    implicitWidth: 24
    implicitHeight: 24
    radius: 12
    color: mouse.containsMouse ? Theme.fillHover : "transparent"

    Accessible.role: Accessible.Button
    Accessible.name: muted ? qsTrId("glances.micButton.unmuteMicrophone") : qsTrId("glances.micButton.muteMicrophone")

    Glyph {
        anchors.centerIn: parent
        size: 13
        color: mic.muted ? Theme.danger : Theme.ink
        text: mic.muted ? LiveStyle.microphoneOff : LiveStyle.microphone
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: mic.clicked()
    }
}
