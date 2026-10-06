// The meeting in a call (mock cl-call, 32): green dot, nick, elapsed in green, a separator, then until when, the next one, or the switch.
import QtQuick
import QtQuick.Layouts
import qs.glances.calendar.widgets
import qs.glances.meeting.live
import qs.services.state
import "../../calendar/widgets/fmt.js" as Fmt

// Elapsed from max(joinedAt, start), green bold tabular; the 1 x 14
// separator on fill hover; the tail (CallTail). With the Switch pill the
// row ends 4 px from the edge.
CompactRow {
    id: call

    readonly property var event: LiveMeeting.event
    readonly property var plan: LiveMeeting.meeting ? LiveMeeting.meeting.switchTo : null
    readonly property var next: plan ? plan.event : null
    readonly property real nextLead: plan ? plan.at - LiveMeeting.now : 0
    readonly property bool switching: next !== null && nextLead <= 120000

    padRight: switching ? 4 : 15

    RecDot {}
    CalText {
        Layout.maximumWidth: 200
        size: 13.5
        bold: true
        elide: Text.ElideRight
        text: call.event ? Fmt.nick(call.event.title) : ""
    }
    CalText {
        size: 13.5
        bold: true
        tnum: true
        color: Theme.success
        text: LiveMeeting.elapsed
    }
    Rectangle {
        implicitWidth: 1
        implicitHeight: 14
        color: Theme.fillHover
    }
    CallTail {
        event: call.event
        next: call.next
        nextLead: call.nextLead
        switching: call.switching
    }
}
