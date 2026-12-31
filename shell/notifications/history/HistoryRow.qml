pragma ComponentBehavior: Bound

// One notification row of the panel's history: avatar, summary, body, time and a Dismiss on hover.
import QtQuick
import qs.notifications
import qs.notifications.notice
import qs.services.state
import qs.ui

Item {
    id: row

    required property var modelData
    required property int index
    readonly property var n: modelData
    // The hub's keyboard focus is on this row.
    property bool focused: false

    // A right click, for the panel's menu (`x`, `y` in this row's space).
    signal menuRequested(var note, Item row, real x, real y)

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: 16
        color: Theme.fillHover
        opacity: rowMouse.containsMouse ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 120
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: 16
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
        visible: row.focused
    }

    SenderAvatar {
        id: icon

        x: 10
        anchors.verticalCenter: parent.verticalCenter
        note: row.n
    }

    Text {
        id: summary

        x: icon.x + icon.width + 10
        y: 9
        width: when.x - x - 8
        elide: Text.ElideRight
        text: NotificationCenter.summaryOf(row.n)
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }

    Text {
        x: summary.x
        anchors.top: summary.bottom
        anchors.topMargin: 2
        width: parent.width - x - 12
        elide: Text.ElideRight
        maximumLineCount: 1
        text: NotificationCenter.bodyOf(row.n).replace(/\s+/g, " ")
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Text {
        id: when

        anchors.right: parent.right
        anchors.rightMargin: 12
        y: 10
        visible: !rowMouse.containsMouse
        text: Qt.formatTime(NotificationCenter.arrivedAt(row.n), "HH:mm") // i18n: not text
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        font.features: {
            "tnum": 1
        }
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }

    MouseArea {
        id: rowMouse

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: event => {
            if (event.button === Qt.RightButton)
                row.menuRequested(row.n, row, event.x, event.y);
            else
                NotificationCenter.open(row.n);
        }
    }

    // Above the row's MouseArea so it takes its own clicks.
    CircleButton {
        anchors.right: parent.right
        anchors.rightMargin: 8
        y: 5
        diameter: 22
        quiet: true
        visible: rowMouse.containsMouse || hovered
        label: qsTrId("notifications.historyRow.dismiss")
        glyph: Theme.glyph.close
        onClicked: NotificationCenter.dismiss(row.n)
    }
}
