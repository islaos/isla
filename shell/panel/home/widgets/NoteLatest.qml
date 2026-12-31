pragma ComponentBehavior: Bound

// The notifications widget's Wide form: the latest one as a history row, and "+N" for the rest.
import QtQuick
import qs.glances.parts
import qs.notifications
import qs.notifications.history

Item {
    id: latest

    required property var host

    NoteEmpty {
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        visible: latest.host.items.length === 0
    }

    Loader {
        x: 4
        width: parent.width - 8 - (rest.visible ? rest.width + 8 : 0)
        height: parent.height
        active: latest.host.items.length > 0

        sourceComponent: HistoryRow {
            modelData: latest.host.items[0]
            index: 0
            focused: latest.host.focusIndex === 0
            onMenuRequested: (note, row, x, y) => latest.host.menu?.showNote(note, row, x, y)
        }
    }

    PillButton {
        id: rest

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        visible: latest.host.items.length > 1
        size: "sm"
        text: "+" + (latest.host.items.length - 1)
        label: qsTrId("panel.noteLatest.showNMore", latest.host.items.length - 1)
        onClicked: latest.host.openScreen()
    }
}
