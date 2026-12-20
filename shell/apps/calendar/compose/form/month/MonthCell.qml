pragma ComponentBehavior: Bound

// One day of the form's month: its number, today in accent, the chosen day filled and a dot when it has events.
import QtQuick
import qs.apps.calendar
import qs.services.state
import qs.services.system
import "../../../core/dates.js" as Dates

Rectangle {
    id: cell

    required property date day
    required property date value
    required property date shown

    signal picked(date when)

    readonly property bool on: Dates.sameDay(day, value)
    readonly property bool today: Dates.sameDay(day, Clock.now)
    readonly property bool busy: CalendarStore.revision >= 0 && CalendarStore.eventsOn(day).length > 0

    height: 30
    radius: 10
    color: on ? Theme.accent : mouse.containsMouse ? Theme.fillHover : "transparent"

    Text {
        anchors.centerIn: parent
        text: cell.day.getDate()
        font.family: Theme.font
        font.pointSize: Theme.pt(12.5)
        font.weight: cell.on || cell.today ? Font.Bold : Font.Normal
        font.features: {
            "tnum": 1
        }
        color: cell.on ? Theme.inkOnAccent : cell.today ? Theme.accent : cell.day.getMonth() !== cell.shown.getMonth() ? Theme.inkFaint : Theme.ink
        renderType: Theme.textRendering
    }
    Rectangle {
        visible: cell.busy && !cell.on
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 3
        width: 3
        height: 3
        radius: 1.5
        color: Theme.inkFaint
    }
    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: cell.picked(cell.day)
    }
}
