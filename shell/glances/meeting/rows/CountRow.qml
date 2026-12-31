// The meeting counting down (mock cl-count, 32): ring 18 in the calendar colour, the nick, m:ss in accent, the clash glyph, the account mark.
import QtQuick
import QtQuick.Layouts
import qs.glances.calendar.widgets
import qs.glances.meeting.live
import qs.glances.parts
import qs.services.state
import qs.ui
import "../../calendar/widgets/fmt.js" as Fmt
import "../../../services/i18n/fill.js" as Fill

// Also the folded waiting room (wait, start) and the folded choice. The
// ring empties over the last 10 min (stroke 2.5, 1 px further from the
// nick); "started 0:42 ago" once started; the danger calendar alert while
// another meeting overlaps (after "Decide later").
CompactRow {
    id: count

    readonly property var event: LiveMeeting.event
    readonly property real lead: LiveMeeting.lead

    Item {
        implicitWidth: 19
        implicitHeight: 18

        Ring {
            size: 18
            stroke: 2.5
            color: count.event ? count.event.color : Theme.accent
            fraction: Math.max(0, count.lead) / 600000
        }
    }
    CalText {
        Layout.maximumWidth: 200
        size: 13.5
        bold: true
        elide: Text.ElideRight
        text: count.event ? Fmt.nick(count.event.title) : ""
    }
    CalText {
        size: 13.5
        bold: true
        tnum: true
        color: Theme.accent
        text: count.lead > 0 ? Fmt.clock(count.lead) : Fill.fill(qsTrId("glances.countRow.startedAgo"), [Fmt.clock(-count.lead)])
    }
    Glyph {
        visible: LiveMeeting.clash !== null
        size: 14
        color: Theme.danger
        text: CalGlyph.calAlert
        Accessible.name: LiveMeeting.clash ? Fill.fill(qsTrId("glances.countRow.overlaps"), [Fmt.nick(LiveMeeting.clash.title)]) : ""
    }
    AccountMark {
        event: count.event
    }
}
