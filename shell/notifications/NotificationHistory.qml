pragma ComponentBehavior: Bound

// Recent notifications list inside the hover panel, with the notifications screen, Do Not Disturb and Clear.
import QtQuick
import qs.services.island
import qs.services.state
import qs.ui

// The last notifications, newest first, inside the expanded island. The
// header row carries the notifications screen (Pending and today's
// history, on this island's deck), Do Not Disturb and Clear; a click on a
// row opens it.
Item {
    id: section

    // While the panel is open the section keeps the rows it opened with: a
    // notification arriving then lands at the top of the list without
    // growing the island. Dismissing still shrinks it.
    property bool hold: false
    property int heldRows: 0
    // Output of the island the panel is on: the expand button opens the
    // notifications screen on its deck.
    property string screenName

    readonly property var items: NotificationCenter.history
    readonly property int rowHeight: 52
    readonly property int maxRows: 3
    readonly property int fit: Math.min(items.length, maxRows)
    readonly property int rows: hold ? heldRows : fit

    implicitHeight: 40 + (rows > 0 ? rows * rowHeight + 6 : 0)

    onHoldChanged: heldRows = fit
    onFitChanged: {
        if (fit < heldRows)
            heldRows = fit;
    }

    Rectangle {
        anchors.fill: parent
        radius: Math.min(20, height / 2)
        color: Theme.raised
    }

    Text {
        x: 16
        height: 40
        verticalAlignment: Text.AlignVCenter
        text: IslaState.dnd ? (section.items.length > 0 ? "Notifications, silenced" : "Do not disturb is on")
            : section.rows === 0 && section.items.length > 0 ? (section.items.length === 1 ? "1 new notification" : section.items.length + " new notifications")
            : section.items.length > 0 ? "Notifications"
            : "No notifications"
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: section.items.length > 0 ? Font.Bold : Font.Normal
        color: section.items.length > 0 ? Theme.inkDim : Theme.inkFaint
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
            label: "Open all notifications"
            // nf-md-arrow_expand
            glyph: String.fromCodePoint(0xF0616)
            onClicked: Decks.deck(section.screenName)?.openScreen("notifications")
        }

        CircleButton {
            diameter: 30
            quiet: !IslaState.dnd
            on: IslaState.dnd
            label: IslaState.dnd ? "Turn off Do not disturb" : "Turn on Do not disturb"
            glyph: IslaState.dnd ? Theme.glyph.bellOff : Theme.glyph.bell
            onClicked: IslaState.toggleDnd()
        }
        CircleButton {
            diameter: 30
            quiet: true
            visible: section.items.length > 0
            label: "Clear all notifications"
            glyph: Theme.glyph.clearAll
            onClicked: NotificationCenter.clearHistory()
        }
    }

    ListView {
        id: list

        x: 6
        y: 40
        width: parent.width - 12
        height: section.rows * section.rowHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: section.items

        delegate: Item {
            id: row

            required property var modelData
            readonly property var n: modelData

            width: list.width
            height: section.rowHeight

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

            Artwork {
                id: icon

                x: 10
                anchors.verticalCenter: parent.verticalCenter
                size: 32
                icon: !NotificationCenter.hasPicture(row.n)
                fallback: Theme.glyph.bell
                source: NotificationCenter.iconFor(row.n)
                // One fill step over the raised group.
                color: icon.bare ? "transparent" : Theme.fillHover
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
                text: Qt.formatTime(NotificationCenter.arrivedAt(row.n), "HH:mm")
                font.family: Theme.font
                font.pixelSize: Theme.fs(11)
                font.features: { "tnum": 1 }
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
                        NotificationCenter.dismiss(row.n);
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
                label: "Dismiss"
                glyph: Theme.glyph.close
                onClicked: NotificationCenter.dismiss(row.n)
            }
        }
    }
}
