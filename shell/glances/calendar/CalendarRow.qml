// The Calendário row in the pill: glyph, the next event's time in the accent, its title and how soon.
import QtQuick
import qs.glances.kit
import qs.glances.parts
import qs.services.calendar
import qs.services.state
import qs.services.system
import qs.ui
import "agenda.js" as Agenda

GlanceRow {
    id: row

    readonly property var next: Calendar.next

    implicitWidth: line.implicitWidth + 28
    implicitHeight: 32

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 15
            color: Theme.inkDim
            text: String.fromCodePoint(0xF00F6)
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            bold: true
            tnum: true
            color: Theme.accent
            text: Agenda.hm(row.next ? row.next.start : null)
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 220)
            elide: Text.ElideRight
            text: row.next ? row.next.title : ""
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            tnum: true
            color: Theme.inkDim
            // Clock.now ticks each minute; the count itself is to the second.
            text: Clock.now.getTime() > 0 ? Agenda.until(row.next, Date.now()) : ""
        }
    }
}
