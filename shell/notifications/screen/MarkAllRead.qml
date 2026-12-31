// The notifications screen's foot: "Mark all as read" with the double check, empties Pending.
import QtQuick
import qs.services.state
import qs.ui

// 40 tall, radius 20 on the raised group, text 13 at 16, the accent check 17 at 14
// from the right (gestures mock `.x-pclear`). `more` counts Pending the
// list above does not show. Unavailable (nothing pending) it fades to 45%.
Rectangle {
    id: foot

    property bool available: true
    property int more: 0

    signal clicked

    radius: 20
    color: mouse.containsMouse && available ? Qt.tint(Theme.raised, Theme.fill) : Theme.raised
    opacity: available ? 1 : 0.45
    activeFocusOnTab: available

    Accessible.role: Accessible.Button
    Accessible.name: label.text
    Accessible.onPressAction: if (available)
        clicked()
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()

    Behavior on color {
        ColorAnimation {
            duration: 120
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: 22
        color: "transparent"
        border.width: 2
        border.color: Theme.ink
        visible: foot.activeFocus
    }

    Text {
        id: label

        x: 16
        anchors.verticalCenter: parent.verticalCenter
        text: foot.more > 0 ? qsTrId("notifications.markAllRead.markAllAsReadN", foot.more) : qsTrId("notifications.markAllRead.markAllAsRead")
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.ink
        renderType: Theme.textRendering
    }

    Glyph {
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        size: 17
        // nf-md-check_all
        text: String.fromCodePoint(0xF012D)
        color: Theme.accent
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        enabled: foot.available
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: foot.clicked()
    }
}
