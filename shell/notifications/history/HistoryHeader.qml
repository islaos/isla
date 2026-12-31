// The panel history's header row: the count line, Show more, Do not disturb and Clear all.
import QtQuick
import qs.notifications
import qs.services.state
import qs.ui

// `count` notifications, `rows` of them shown; a click on the row (or
// Enter) opens the notifications screen.
Item {
    id: header

    property int count: 0
    property int rows: 0
    // The hub's keyboard focus is on the header.
    property bool focused: false

    signal activated
    signal expand
    signal cleared

    width: parent.width
    height: 40

    // The header opens the notifications screen, like its expand button.
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: header.activated()
    }

    Rectangle {
        anchors.fill: parent
        radius: 20
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
        visible: header.focused
    }

    Text {
        x: 16
        height: 40
        verticalAlignment: Text.AlignVCenter
        text: IslaState.dnd ? qsTrId("notifications.historyHeader.doNotDisturbIsOn") : header.count > 0 ? qsTrId("notifications.historyHeader.nNewNotificationS", header.count) : qsTrId("notifications.historyHeader.noNotifications")
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        color: IslaState.dnd ? Theme.inkDim : header.count > 0 ? Theme.ink : Theme.inkFaint
        renderType: Theme.textRendering
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 5
        y: 5
        spacing: 2

        CircleButton {
            diameter: 30
            quiet: true
            visible: header.count > header.rows
            label: qsTrId("notifications.historyHeader.showNMore", header.count - header.rows)
            // nf-md-arrow_expand
            glyph: String.fromCodePoint(0xF0616)
            onClicked: header.expand()
        }

        CircleButton {
            diameter: 30
            quiet: !IslaState.dnd
            on: IslaState.dnd
            label: IslaState.dnd ? qsTrId("notifications.historyHeader.turnOffDoNotDisturb") : qsTrId("notifications.historyHeader.turnOnDoNotDisturb")
            glyph: IslaState.dnd ? Theme.glyph.bellOff : Theme.glyph.bell
            onClicked: IslaState.toggleDnd()
        }
        CircleButton {
            diameter: 30
            quiet: true
            enabled: header.count > 0
            opacity: enabled ? 1 : 0.4
            label: qsTrId("notifications.historyHeader.clearAll")
            glyph: Theme.glyph.clearAll
            onClicked: {
                NotificationCenter.clearHistory(true);
                header.cleared();
            }
        }
    }
}
