pragma ComponentBehavior: Bound

// The latest notifications on the panel, with the notifications screen, Do not disturb and Clear.
import QtQuick
import qs.notifications.notice
import qs.services.island
import qs.services.state
import qs.ui
import qs.ui.scroll

// The last notifications, newest first, inside the panel. The header row
// opens the notifications screen (Pending and today's history, on this
// island's deck), and carries Do not disturb and Clear; a click on a row
// opens it. `focusIndex` is the hub's keyboard focus (0 the header, then
// the rows; -1 none) and activate(i) what Enter does there.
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

    // A right click on a row (`x`, `y` in the row's own space), for the
    // panel's menu; Clear all was pressed (the panel offers Undo).
    signal menuRequested(var note, Item row, real x, real y)
    signal cleared

    readonly property var items: NotificationCenter.history
    readonly property int rowHeight: 52
    property int maxRows: 3
    // The header, then the rows: the hub's keyboard stops.
    readonly property int count: 1 + rows
    property int focusIndex: -1
    readonly property int fit: Math.min(items.length, maxRows)
    // The empty line's room always fits one row, so a first arrival shows.
    readonly property int rows: hold ? Math.max(heldRows, Math.min(fit, 1)) : fit

    // An empty history keeps one row's room for its quiet line, so the
    // panel does not jump when the last notification goes.
    implicitHeight: 40 + Math.max(rows, 1) * rowHeight + 6

    onHoldChanged: heldRows = fit
    onFitChanged: {
        if (fit < heldRows)
            heldRows = fit;
    }

    function activate(i) {
        if (i === 0)
            openScreen();
        else if (items[i - 1])
            NotificationCenter.open(items[i - 1]);
    }

    // The notifications screen, which goes back to the panel when it closes.
    function openScreen() {
        const d = Decks.deck(screenName);
        if (d)
            d.hub.run(() => d.openScreen("notifications"));
    }

    Rectangle {
        anchors.fill: parent
        radius: Math.min(20, height / 2)
        color: Theme.raised
    }

    // The header opens the notifications screen, like its expand button.
    MouseArea {
        width: parent.width
        height: 40
        cursorShape: Qt.PointingHandCursor
        onClicked: section.activate(0)
    }

    Rectangle {
        width: parent.width
        height: 40
        radius: 20
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
        visible: section.focusIndex === 0
    }

    Text {
        x: 16
        height: 40
        verticalAlignment: Text.AlignVCenter
        text: IslaState.dnd ? "Do not disturb is on"
            : section.items.length > 0 ? section.items.length + (section.items.length === 1 ? " new notification" : " new notifications")
            : "No notifications"
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        color: IslaState.dnd ? Theme.inkDim : section.items.length > 0 ? Theme.ink : Theme.inkFaint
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
            visible: section.items.length > section.rows
            label: "Show " + (section.items.length - section.rows) + " more"
            // nf-md-arrow_expand
            glyph: String.fromCodePoint(0xF0616)
            onClicked: section.openScreen()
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
            enabled: section.items.length > 0
            opacity: enabled ? 1 : 0.4
            label: "Clear all"
            glyph: Theme.glyph.clearAll
            onClicked: {
                NotificationCenter.clearHistory(true);
                section.cleared();
            }
        }
    }

    // The quiet line of an empty history, in one row's room.
    Row {
        x: 16
        y: 40
        height: section.rowHeight
        spacing: 10
        visible: section.items.length === 0

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 16
            color: Theme.inkFaint
            text: IslaState.dnd ? Theme.glyph.bellOff : Theme.glyph.check
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: IslaState.dnd ? "New notifications wait here quietly." : "You are all caught up."
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkFaint
            renderType: Theme.textRendering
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
            required property int index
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

            Rectangle {
                anchors.fill: parent
                anchors.margins: 2
                radius: 16
                color: "transparent"
                border.width: 2
                border.color: Theme.accent
                visible: section.focusIndex === row.index + 1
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
                        section.menuRequested(row.n, row, event.x, event.y);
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

        EdgeScroll {}
    }
}
