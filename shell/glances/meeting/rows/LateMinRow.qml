// The meeting long started, or the late row folded (mock cl-late-min, 32): dot, nick, "· started 11 min ago", the round video button.
import QtQuick
import QtQuick.Layouts
import qs.glances.calendar.widgets
import qs.glances.meeting.live
import qs.services.calendar
import qs.services.state
import "../../calendar/widgets/fmt.js" as Fmt
import "../../../services/i18n/fill.js" as Fill

// .cl-lm: the compact row ending 4 px from the edge; the 8 px dot in the
// calendar colour, the nick bold (max 200), the lateness ink dim, the
// account mark and a 24 px accent video button (glyph 14) that joins.
CompactRow {
    id: lateMin

    readonly property var event: LiveMeeting.event

    padRight: 4

    Rectangle {
        implicitWidth: 8
        implicitHeight: 8
        radius: 4
        color: lateMin.event ? lateMin.event.color : Theme.accent
    }
    CalText {
        Layout.maximumWidth: 200
        size: 13.5
        bold: true
        elide: Text.ElideRight
        text: lateMin.event ? Fmt.nick(lateMin.event.title) : ""
    }
    CalText {
        size: 13.5
        color: Theme.inkDim
        text: Fill.fill(qsTrId("glances.lateMinRow.started"), [Fmt.rel(LiveMeeting.lead)])
    }
    AccountMark {
        event: lateMin.event
    }
    IconButton {
        implicitWidth: 24
        implicitHeight: 24
        accent: true
        glyphSize: 14
        glyph: CalGlyph.video
        label: qsTrId("glances.lateMinRow.join")
        onClicked: Calendar.join(lateMin.event.id)
    }
}
