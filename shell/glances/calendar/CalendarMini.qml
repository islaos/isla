// The Calendário bubble: the next event's time in the accent.
import QtQuick
import qs.glances.parts
import qs.services.calendar
import qs.services.state
import qs.ui
import "agenda.js" as Agenda

Item {
    implicitWidth: line.implicitWidth
    implicitHeight: 32

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 6

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 13
            color: Theme.inkDim
            text: String.fromCodePoint(0xF00F6)
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            bold: true
            tnum: true
            color: Theme.accent
            text: Agenda.hm(Calendar.next ? Calendar.next.start : null)
        }
    }
}
