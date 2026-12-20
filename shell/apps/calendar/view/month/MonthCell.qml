pragma ComponentBehavior: Bound

// One day of the month grid: the number chip (today in the accent), up to 3 items, then "+N"; a click opens the agenda there.
import QtQuick
import qs.apps.calendar
import qs.services.state
import qs.services.system
import "../calendar-days.js" as Days

Rectangle {
    id: cell

    required property var view
    required property date day
    required property bool outside
    property bool cursor: false

    readonly property bool today: Days.sameDay(day, Clock.now)
    readonly property bool past: day < Days.dayOf(Clock.now)
    readonly property var events: CalendarStore.revision >= 0 ? CalendarStore.eventsOn(day).filter(x => x.allDay || Days.sameDay(x.start, day)) : []
    readonly property int shown: Math.min(3, events.length)

    radius: 10
    clip: true
    opacity: outside ? 0.4 : 1
    color: today ? Qt.alpha(Theme.accent, 0.1) : mouse.containsMouse ? Theme.fill : Qt.alpha(Theme.ink, 0.035)
    border.width: cursor ? 2 : 0
    border.color: Theme.accent

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: cell.view.openDay(cell.day)
    }

    Column {
        id: column

        x: 4
        y: 4
        width: parent.width - 8
        spacing: 1

        Rectangle {
            width: Math.max(20, number.implicitWidth + 10)
            height: 18
            radius: 9
            color: cell.today ? Theme.accent : "transparent"

            Text {
                id: number

                anchors.centerIn: parent
                text: cell.day.getDate()
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.weight: cell.past && !cell.today ? Font.Normal : Font.Bold
                color: cell.today ? Theme.inkOnAccent : cell.past ? Theme.inkDim : Theme.ink
                renderType: Theme.textRendering
            }
        }

        Repeater {
            model: cell.events.slice(0, cell.shown)

            MonthItem {
                required property var modelData

                width: column.width
                event: modelData
                view: cell.view
                now: Clock.now
                selected: cell.view.selectedId === modelData.id
                onClicked: cell.view.select(modelData.id)
            }
        }

        Rectangle {
            visible: cell.events.length > cell.shown
            width: more.implicitWidth + 8
            height: 15
            radius: 5
            color: moreMouse.containsMouse ? Theme.fillHover : "transparent"

            Text {
                id: more

                anchors.centerIn: parent
                text: "+" + (cell.events.length - cell.shown)
                font.family: Theme.font
                font.pixelSize: Theme.fs(11)
                font.weight: Font.Bold
                color: moreMouse.containsMouse ? Theme.ink : Theme.inkDim
                renderType: Theme.textRendering
            }
            MouseArea {
                id: moreMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: cell.view.openDay(cell.day)
            }
        }
    }
}
