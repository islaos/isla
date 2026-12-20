pragma ComponentBehavior: Bound

// One day of the week grid: a left line, today's tint, the timed blocks in overlap lanes and the now line.
import QtQuick
import qs.apps.calendar
import qs.services.state
import qs.services.system
import "week-layout.js" as Layout
import "../calendar-days.js" as Days

Item {
    id: column

    required property var view
    required property date day

    readonly property bool today: Days.sameDay(day, Clock.now)
    readonly property var blocks: CalendarStore.revision >= 0 ? Layout.blocks(day, CalendarStore.eventsOn(day).filter(x => !x.allDay && Days.sameDay(x.start, day))) : []
    readonly property int nowMin: Days.minutesOf(Clock.now)

    Rectangle {
        anchors.fill: parent
        visible: column.today
        color: Qt.alpha(Theme.accent, 0.05)
    }
    Rectangle {
        width: 1
        height: parent.height
        color: Theme.line
    }

    Repeater {
        model: column.blocks

        WeekBlock {
            required property var modelData

            x: modelData.lane / modelData.lanes * column.width + 2
            y: modelData.top
            width: column.width / modelData.lanes - 4
            height: modelData.height
            event: modelData.event
            lanes: modelData.lanes
            now: Clock.now
            view: column.view
            selected: column.view.selectedId === modelData.event.id
            cursor: column.view.cursorShown && column.view.cursorId === modelData.event.id && !selected
            onClicked: column.view.select(modelData.event.id)
        }
    }

    Item {
        y: (column.nowMin - Layout.H0 * 60) / 60 * Layout.HH
        z: 3
        width: parent.width
        visible: column.today && column.nowMin >= Layout.H0 * 60 && column.nowMin <= Layout.H1 * 60

        Rectangle {
            x: -1
            y: -1
            width: parent.width + 1
            height: 2
            color: Theme.danger
        }
        Rectangle {
            x: -4
            y: -4
            width: 8
            height: 8
            radius: 4
            color: Theme.danger
        }
    }
}
