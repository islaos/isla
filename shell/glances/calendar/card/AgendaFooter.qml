// The Agenda card's footer: New event (N) and Open calendar (A) side by side, 40 tall; an empty day keeps only Open calendar.
import QtQuick
import QtQuick.Layouts
import qs.glances.calendar.widgets
import qs.services.calendar

RowLayout {
    id: foot

    property bool empty: false

    spacing: 8

    CalButton {
        visible: !foot.empty
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.preferredHeight: 40
        glyph: CalGlyph.calPlus
        text: qsTrId("glances.agendaFooter.newEvent")
        keyCap: "N"
        onClicked: Calendar.newEvent()
    }
    CalButton {
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.preferredHeight: 40
        glyph: CalGlyph.calMonth
        text: qsTrId("glances.agendaFooter.openCalendar")
        keyCap: "A"
        onClicked: Calendar.openApp()
    }
}
