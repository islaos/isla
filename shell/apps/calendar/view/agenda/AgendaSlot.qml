pragma ComponentBehavior: Bound
// One agenda slot: a day header, an event row, the now line or the empty line, by the item's kind.
import QtQuick
import qs.apps.calendar.view.rows
import qs.services.state
import "../calendar-days.js" as Days

Loader {
    id: slot

    required property var agenda
    required property var modelData
    readonly property string kind: modelData.kind
    // The minute this slot shows: the list's on screen, else the one
    // catchUp last gave it (taken once on creation, not bound).
    property var lagNow: null
    readonly property date rowNow: agenda.seen || !lagNow ? agenda.now : lagNow

    Component.onCompleted: lagNow = agenda.now

    width: agenda.width
    height: (item as Item)?.height ?? 8
    sourceComponent: kind === "head" ? headComponent : kind === "row" ? rowComponent : kind === "now" ? nowComponent : kind === "none" ? noneComponent : null

    Component {
        id: headComponent

        DayHeader {
            day: slot.modelData.day
            now: slot.rowNow
        }
    }
    Component {
        id: rowComponent

        EventRow {
            event: slot.modelData.event
            view: slot.agenda.view
            now: slot.rowNow
            selected: slot.agenda.view.selectedId === slot.modelData.event.id
            onClicked: slot.agenda.view.select(slot.modelData.event.id)
        }
    }
    Component {
        id: nowComponent

        NowLine {
            barX: 20 + slot.agenda.clock.column
        }
    }
    Component {
        id: noneComponent

        Text {
            leftPadding: 30 + slot.agenda.clock.column
            topPadding: 6
            bottomPadding: 10
            text: Days.sameDay(slot.modelData.day, slot.rowNow) ? qsTrId("calendar.agendaSlot.nothingScheduledToday") : qsTrId("calendar.agendaSlot.nothingScheduled")
            font.family: Theme.font
            font.pointSize: Theme.pt(12.5)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
}
