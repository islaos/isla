// The meeting bubble's mini: the countdown (accent, "+" and danger once late), the elapsed time in a call, or the ended minutes.
import QtQuick
import qs.glances.call.parts
import qs.glances.meeting.live
import qs.services.state
import qs.ui

// Mock MINI.meet: 32 tall, gap 6, 14 bold tabular. In a call a green dot
// and the elapsed time in green; ended, a green check and "32 min";
// otherwise the video glyph dim and the countdown.
Item {
    id: mini

    readonly property string phase: LiveMeeting.phase
    readonly property real lead: LiveMeeting.lead

    implicitWidth: line.implicitWidth
    implicitHeight: 32

    Row {
        id: line

        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        LiveDot {
            anchors.verticalCenter: parent.verticalCenter
            visible: mini.phase === "call"
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: mini.phase !== "call"
            size: 13
            color: mini.phase === "ended" ? Theme.success : Theme.inkDim
            text: mini.phase === "ended" ? LiveStyle.checkCircle : LiveStyle.video
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: mini.phase === "call" ? LiveMeeting.elapsed : mini.phase === "ended" ? LiveMeeting.endedMin + " min" : (mini.lead < 0 ? "+" : "") + LiveStyle.clockText(mini.lead)
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            font.features: {
                "tnum": 1
            }
            color: mini.phase === "call" ? Theme.success : mini.phase === "ended" ? Theme.ink : mini.lead < 0 ? Theme.danger : Theme.accent
            renderType: Theme.textRendering
        }
    }
}
