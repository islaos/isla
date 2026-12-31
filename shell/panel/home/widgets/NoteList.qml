pragma ComponentBehavior: Bound

// The notifications widget's Large form: the history's header (count, Do not disturb, Clear all) over two rows.
import QtQuick
import qs.notifications
import qs.notifications.history
import qs.notifications.undo

Item {
    id: list

    required property var host

    HistoryHeader {
        count: list.host.items.length
        rows: list.host.rows
        focused: list.host.focusIndex === 0
        onActivated: list.host.openScreen()
        onExpand: list.host.openScreen()
        onCleared: ToastBus.show(list.host.screenName, qsTrId("panel.noteList.historyCleared"), qsTrId("panel.noteList.undo"), NotificationCenter.clearing.undo)
    }

    NoteEmpty {
        x: 16
        y: 74
        visible: list.host.items.length === 0
    }

    Column {
        x: 6
        y: 40
        width: parent.width - 12

        Repeater {
            model: list.host.items.slice(0, list.host.rows)

            delegate: HistoryRow {
                width: parent.width
                height: 46
                focused: list.host.focusIndex === index + 1
                onMenuRequested: (note, row, x, y) => list.host.menu?.showNote(note, row, x, y)
            }
        }
    }
}
