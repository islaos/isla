// The form's when row: the date chip (mini month), the start and end times (typeable, 15 min list), hidden times for all day.
import QtQuick
import qs.apps.calendar.compose.kit
import qs.apps.calendar.compose.kit.chip
import qs.services.state
import qs.ui
import "../../core/dates.js" as Dates
import "../glyphs.js" as G

Flow {
    id: when

    required property var form
    property alias startField: startField
    property alias endField: endField

    spacing: 6

    Chip {
        id: dateChip

        size: 30
        pad: 8
        glyph: G.calBlank
        tail: G.chevronDown
        text: Dates.dateShort(when.form.f.day)
        onClicked: when.form.openDate(dateChip)
    }
    TimeField {
        id: startField

        visible: !when.form.f.allDay
        label: qsTrId("calendar.whenRow.start")
        value: when.form.f.start
        onOpened: anchor => when.form.openTimes("start", anchor)
        onClosed: when.form.menus.timePop.close()
        onEdited: when.form.menus.timeEdited()
        onCommitted: hm => when.form.setStart(hm)
        onKeyPressed: event => when.form.handleKey(event)
    }
    Glyph {
        height: 30
        visible: !when.form.f.allDay
        text: G.arrowRight
        size: 14
        color: Theme.inkFaint
    }
    TimeField {
        id: endField

        visible: !when.form.f.allDay
        label: qsTrId("calendar.whenRow.end")
        value: when.form.f.end
        onOpened: anchor => when.form.openTimes("end", anchor)
        onClosed: when.form.menus.timePop.close()
        onEdited: when.form.menus.timeEdited()
        onCommitted: hm => when.form.set("end", hm)
        onKeyPressed: event => when.form.handleKey(event)
    }
}
