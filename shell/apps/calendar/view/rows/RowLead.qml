// The leading cells of an event row: the date (search rows), the start time and length, and the colour bar.
import QtQuick
import qs.apps.calendar.view.kit
import qs.services.state
import "../../core/dates.js" as Dates
import "../calendar-days.js" as Days

Row {
    id: lead

    required property var ev
    required property date now
    property bool searchRow: false
    readonly property real timeHeight: timeColumn.implicitHeight

    x: 10
    spacing: 10

    ClockWidth {
        id: clock
    }

    Column {
        anchors.verticalCenter: parent.verticalCenter
        width: 46
        visible: lead.searchRow
        spacing: 2

        Text {
            text: Days.dayName(lead.ev.start.getDay()) + " " + lead.ev.start.getDate()
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            text: Days.monthName(lead.ev.start.getMonth(), true) + (lead.ev.start.getFullYear() !== lead.now.getFullYear() ? " " + lead.ev.start.getFullYear() : "")
            font.family: Theme.font
            font.pointSize: Theme.pt(11.5)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
    Column {
        id: timeColumn

        anchors.verticalCenter: parent.verticalCenter
        width: clock.column
        spacing: 2

        Text {
            text: lead.ev.allDay ? qsTrId("calendar.rowLead.allDay") : Dates.hm(lead.ev.start)
            font.family: Theme.font
            font.pointSize: Theme.pt(lead.ev.allDay ? 11.5 : 13.5)
            font.weight: lead.ev.allDay || lead.searchRow ? Font.Normal : Font.Bold
            color: lead.ev.allDay ? Theme.inkFaint : lead.searchRow ? Theme.inkDim : Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            visible: !lead.ev.allDay
            text: Dates.dur(Days.lengthMin(lead.ev))
            font.family: Theme.font
            font.pointSize: Theme.pt(11.5)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 4
        height: lead.height - 16
        radius: 2
        color: lead.ev.invite ? "transparent" : lead.ev.color
        border.width: lead.ev.invite ? 1.5 : 0
        border.color: lead.ev.color
    }
}
