pragma ComponentBehavior: Bound

// The latest notifications on the panel, with the notifications screen, Do not disturb and Clear.
import QtQuick
import qs.notifications.history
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

    HistoryHeader {
        count: section.items.length
        rows: section.rows
        focused: section.focusIndex === 0
        onActivated: section.activate(0)
        onExpand: section.openScreen()
        onCleared: section.cleared()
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
            text: IslaState.dnd ? qsTrId("notifications.notificationHistory.newNotificationsWaitHereQuietly") : qsTrId("notifications.notificationHistory.youAreAllCaughtUp")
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

        delegate: HistoryRow {
            width: list.width
            height: section.rowHeight
            focused: section.focusIndex === index + 1
            onMenuRequested: (note, row, x, y) => section.menuRequested(note, row, x, y)
        }

        EdgeScroll {}
    }
}
