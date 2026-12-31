// The call over (mock cl-ended, 32): a green check, "<nick> ended" bold and "· 15 min" ink dim, shown 4 s.
import QtQuick
import qs.glances.calendar.widgets
import qs.glances.meeting.live
import qs.services.state
import qs.ui
import "../../calendar/widgets/fmt.js" as Fmt
import "../../../services/i18n/fill.js" as Fill

CompactRow {
    Glyph {
        size: 16
        color: Theme.success
        text: CalGlyph.checkCircle
    }
    CalText {
        size: 13.5
        bold: true
        text: LiveMeeting.event ? Fill.fill(qsTrId("glances.endedRow.ended"), [Fmt.nick(LiveMeeting.event.title)]) : ""
    }
    CalText {
        size: 13.5
        color: Theme.inkDim
        text: "· " + Fmt.dur(LiveMeeting.endedMin)
    }
}
