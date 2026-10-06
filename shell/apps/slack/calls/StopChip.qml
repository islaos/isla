// The huddle segment's solid red Stop chip, 22 tall: stops sharing the screen through Slack's own control.
import QtQuick
import qs.apps.slack
import qs.services.state
import qs.ui

// Uncovered when the pointer is on the sharing segment (HuddleSlot).
Rectangle {
    readonly property bool hovered: stopMouse.containsMouse

    implicitWidth: stopRow.implicitWidth + 17
    width: implicitWidth
    height: 22
    radius: 11
    color: stopMouse.containsMouse ? Qt.lighter(Theme.danger, 1.08) : Theme.danger
    scale: stopMouse.pressed ? 0.94 : 1

    Behavior on scale {
        NumberAnimation {
            duration: 140
            easing.type: Easing.OutCubic
        }
    }

    Row {
        id: stopRow

        x: 7
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 13
            color: "#ffffff"
            text: CallStyle.stop
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Stop"
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.Bold
            color: "#ffffff"
            renderType: Text.NativeRendering
        }
    }

    MouseArea {
        id: stopMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: SlackCalls.action("share")
    }
}
