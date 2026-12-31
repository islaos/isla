// The call row's tail (mock .cl-tail): "until 10:15", "Next: 1:1 at 11:00", or the switch "→ Vendor in 1:50 [Switch]".
import QtQuick
import QtQuick.Layouts
import qs.glances.calendar.widgets
import qs.services.calendar
import qs.services.state
import qs.ui
import "../../calendar/widgets/fmt.js" as Fmt
import "../../../services/i18n/fill.js" as Fill
import "../live/markup.js" as Markup

// Gap 6, ink faint, tabular. Switching (the planned next meeting within
// 2 min): arrow_right 15 accent, its nick bold ink, "in 1:50" (or
// "started") bold accent, and Switch: a 24 px accent pill (padding 0 11,
// 12.5 px, 2 px further) that calls Calendar.switchTo.
RowLayout {
    id: tail

    property var event: null
    property var next: null
    property real nextLead: 0
    property bool switching: false

    spacing: 6

    CalText {
        visible: !tail.switching
        size: 13.5
        tnum: true
        color: Theme.inkFaint
        textFormat: Text.StyledText
        text: {
            if (tail.next)
                return Fill.fill(qsTrId("glances.callTail.nextAt"), [Markup.tint(Fmt.nick(tail.next.title), Theme.inkDim, true), Fmt.hm(tail.next.start)]);
            return tail.event ? Fill.fill(qsTrId("glances.callTail.until"), [Fmt.hm(tail.event.end)]) : "";
        }
    }
    Glyph {
        visible: tail.switching
        size: 15
        color: Theme.accent
        text: CalGlyph.arrowRight
    }
    CalText {
        visible: tail.switching
        size: 13.5
        bold: true
        text: tail.next ? Fmt.nick(tail.next.title) : ""
    }
    CalText {
        visible: tail.switching
        size: 13.5
        bold: true
        tnum: true
        color: Theme.accent
        text: tail.nextLead > 0 ? Fill.fill(qsTrId("glances.callTail.in"), [Fmt.clock(tail.nextLead)]) : qsTrId("glances.callTail.started")
    }
    CalButton {
        Layout.leftMargin: 2
        visible: tail.switching
        implicitHeight: 24
        size: "sm"
        pad: 11
        textSize: 12.5
        look: "accent"
        text: qsTrId("glances.callTail.switch")
        onClicked: Calendar.switchTo(tail.next.id)
    }
}
