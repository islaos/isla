pragma ComponentBehavior: Bound

// The "+N" button of the tray row: the apps that do not fit, listed by the owner.
import QtQuick
import qs.panel.hub
import qs.services.state

Rectangle {
    id: more

    required property var row

    width: 30
    height: 30
    radius: 15
    visible: row.hidden.length > 0
    color: moreMouse.containsMouse ? Theme.fillHover : "transparent"

    Accessible.role: Accessible.Button
    Accessible.name: qsTrId("panel.trayMoreButton.nMoreTrayAppS", row.hidden.length)

    Text {
        anchors.centerIn: parent
        text: "+" + more.row.hidden.length
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        font.features: {
            "tnum": 1
        }
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    MouseArea {
        id: moreMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: more.row.moreRequested(more)
    }

    HubRing {
        shown: more.row.focusIndex === more.row.shown
        cornerRadius: 15
    }
}
