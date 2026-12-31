// The toolbar's refresh button: syncs the calendar with the cloud, with a spinning animation while syncing.
import QtQuick
import qs.apps.calendar
import qs.services.state
import qs.ui
import "../kit/glyphs.js" as G

Rectangle {
    id: button

    required property var view

    readonly property bool refreshing: CalendarStore.refreshing

    implicitWidth: 36
    implicitHeight: 36
    radius: 18
    color: mouse.containsMouse ? Theme.fillHover : Theme.fill
    scale: mouse.pressed ? 0.94 : 1

    Accessible.role: Accessible.Button
    Accessible.name: refreshing ? qsTrId("calendar.refreshButton.syncingCalendar") : qsTrId("calendar.refreshButton.refreshCalendar")

    Glyph {
        id: icon

        anchors.centerIn: parent
        text: G.sync
        size: 16
        color: button.refreshing ? Theme.accent : (mouse.containsMouse ? Theme.ink : Theme.inkDim)
        rotation: 0

        NumberAnimation on rotation {
            running: button.refreshing && !Theme.reducedMotion
            loops: Animation.Infinite
            from: 0
            to: 360
            duration: 1000
            onRunningChanged: {
                if (!running)
                    icon.rotation = 0;
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: CalendarStore.refresh()
    }
}
