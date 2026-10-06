// The meeting counting down (calendar LiveCount, 32): ring 18 in the calendar's colour, the title, mm:ss in accent.
import QtQuick
import qs.glances.call.parts
import qs.glances.meeting.live
import qs.services.state

// calendar-final SPEC 6.1: 32 tall, width = content (min 120), padding
// 0 14, gap 8; the ring empties as the start nears; the title bold.
Item {
    id: count

    readonly property real remaining: Math.max(0, LiveMeeting.lead)

    implicitWidth: Math.max(120, line.implicitWidth + 28)
    implicitHeight: 32

    Row {
        id: line

        x: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        CountRing {
            anchors.verticalCenter: parent.verticalCenter
            color: LiveMeeting.tone
            progress: count.remaining / 600
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: LiveMeeting.event ? LiveMeeting.event.title : ""
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: LiveStyle.clockText(count.remaining)
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            font.features: {
                "tnum": 1
            }
            color: Theme.accent
            renderType: Theme.textRendering
        }
    }
}
