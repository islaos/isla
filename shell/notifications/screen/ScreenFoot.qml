// The notifications screen's foot: Mark all as read beside Clear history.
import QtQuick
import qs.control.parts
import qs.notifications
import qs.services.island
import qs.services.state
import qs.ui

// `view` is the screen; Clear history empties at once and the screen's toast offers Undo.
Reveal {
    id: foot

    required property var view

    shown: foot.view.shown && !foot.view.cleared
    delay: 170
    fromScale: 0.97
    width: parent.width
    height: 40

    Row {
        width: parent.width
        height: 40
        spacing: 8

        MarkAllRead {
            width: parent.width - clear.width - 8
            height: 40
            available: foot.view.pending.length > 0
            more: foot.view.more
            onClicked: Pending.clear()
        }

        PillButton {
            id: clear

            anchors.verticalCenter: parent.verticalCenter
            glyph: Theme.glyph.clearAll
            text: qsTrId("notifications.screenFoot.clearHistory")
            onClicked: foot.view.clearAll()
        }
    }
}
