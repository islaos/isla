// The Calendars button: calendar glyph over a stack of up to 4 visible calendar dots, an accent dot when something is hidden.
import QtQuick
import qs.apps.calendar
import qs.services.state
import qs.ui
import "../kit/glyphs.js" as G

Rectangle {
    id: button

    required property var view

    readonly property var usable: CalendarStore.calendars.filter(c => {
        const a = CalendarStore.account(c.accountId);
        return a && a.connected && a.state !== "blocked";
    })
    readonly property var visibleCalendars: usable.filter(c => c.visible && !CalendarStore.account(c.accountId).hidden)
    readonly property bool filtered: visibleCalendars.length < usable.length
    readonly property bool open: view.popover === "calendars"

    implicitWidth: 36
    implicitHeight: 36
    radius: 18
    color: open || mouse.containsMouse ? Theme.fillHover : Theme.fill
    scale: mouse.pressed ? 0.94 : 1

    Accessible.role: Accessible.Button
    Accessible.name: qsTrId("calendar.calendarsButton.calendarsAndAccounts")

    Glyph {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -3
        text: G.calMultiple
        size: 16
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 5
        spacing: -1

        Repeater {
            model: button.visibleCalendars.slice(0, 4)

            Rectangle {
                required property var modelData

                width: 9
                height: 9
                radius: 4.5
                color: modelData.color
                border.width: 1.5
                border.color: Theme.mix(Theme.sheet, Theme.ink, 0.15)
            }
        }
    }

    Rectangle {
        x: parent.width - 10
        y: 4
        width: 6
        height: 6
        radius: 3
        visible: button.filtered
        color: Theme.accent
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.view.openCalendars()
    }

    Component.onCompleted: view.calendarsAnchor = button
}
