// The notifications screen's stack: head, Pending, Earlier, the foot, each settling in on its own delay.
import QtQuick
import qs.notifications
import qs.ui

// `view` is the screen (its state, rows and actions). Sections are 10 apart.
Column {
    id: column

    required property var view

    x: 12
    y: 14
    width: parent.width - 24
    spacing: 10

    Reveal {
        shown: column.view.shown
        delay: 60
        width: parent.width
        height: head.implicitHeight
        transformOrigin: Item.Left

        ScreenHead {
            id: head

            width: parent.width
            glyph: String.fromCodePoint(0xF1296)
            title: qsTrId("notifications.notificationsColumn.notifications")
            sub: column.view.subLine()
            back: column.view.fromPanel
            backLabel: column.view.backLabel
            onBackRequested: column.view.goBack()
        }
    }

    ScreenSection {
        shown: column.view.shown && !column.view.cleared
        delay: 90
        text: qsTrId("notifications.notificationsColumn.pending")
    }

    Reveal {
        shown: column.view.shown && column.view.cleared
        delay: 100
        fromScale: 0.97
        width: parent.width
        height: clearedNote.implicitHeight

        ClearedNote {
            id: clearedNote

            width: parent.width
        }
    }

    Reveal {
        shown: column.view.shown && !column.view.cleared
        delay: 100
        fromScale: 0.97
        width: parent.width
        height: pendingList.implicitHeight

        NoticeList {
            id: pendingList

            width: parent.width
            model: column.view.pendingShown
            now: column.view.now
            replying: column.view.replying
            empty: qsTrId("notifications.notificationsColumn.allRead")
            onOpenRequested: n => column.view.openRow(n)
            onReplyRequested: n => column.view.replying = n
            onReplyClosed: n => column.view.closeReply(n)
        }
    }

    ScreenSection {
        shown: column.view.shown && column.view.older.length > 0
        delay: 130
        text: qsTrId("notifications.notificationsColumn.earlier")
    }

    Reveal {
        shown: column.view.shown && column.view.older.length > 0
        delay: 140
        fromScale: 0.97
        width: parent.width
        height: olderList.implicitHeight

        NoticeList {
            id: olderList

            width: parent.width
            model: column.view.older
            now: column.view.now
            faded: true
            replying: column.view.replying
            onOpenRequested: n => column.view.openRow(n)
            onReplyRequested: n => column.view.replying = n
            onReplyClosed: n => column.view.closeReply(n)
        }
    }

    ScreenFoot {
        view: column.view
    }
}
