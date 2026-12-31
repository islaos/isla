// The meeting bubble's mini: the elapsed time in a call, the countdown ("now" once started), or the ended minutes.
import QtQuick
import qs.glances.calendar.widgets
import qs.glances.meeting.live
import qs.glances.meeting.rows
import qs.services.state
import qs.ui
import "../calendar/widgets/fmt.js" as Fmt

// calendar-final SPEC 5.1.1 (mock .cb, gap 7, 13.5 bold tabular): in a
// call the green dot with its halo and the elapsed time in green; ended a
// green check and "15 min"; otherwise an 8 px dot in the calendar colour
// and m:ss in the accent. The bubble springs to the width.
Item {
    id: mini

    readonly property string phase: LiveMeeting.phase
    readonly property var event: LiveMeeting.event

    implicitWidth: line.implicitWidth
    implicitHeight: 32

    Row {
        id: line

        anchors.verticalCenter: parent.verticalCenter
        spacing: 7

        RecDot {
            anchors.verticalCenter: parent.verticalCenter
            visible: mini.phase === "call"
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: mini.phase === "ended"
            size: 15
            color: Theme.success
            text: CalGlyph.checkCircle
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: mini.phase !== "call" && mini.phase !== "ended"
            width: 8
            height: 8
            radius: 4
            color: mini.event ? mini.event.color : Theme.accent
        }
        CalText {
            anchors.verticalCenter: parent.verticalCenter
            size: 13.5
            bold: true
            tnum: true
            color: mini.phase === "call" ? Theme.success : mini.phase === "ended" ? Theme.ink : Theme.accent
            text: {
                if (mini.phase === "call")
                    return LiveMeeting.elapsed;
                if (mini.phase === "ended")
                    return Fmt.dur(LiveMeeting.endedMin);
                return LiveMeeting.lead > 0 ? Fmt.clock(LiveMeeting.lead) : qsTrId("glances.meetingMini.now");
            }
        }
    }
}
