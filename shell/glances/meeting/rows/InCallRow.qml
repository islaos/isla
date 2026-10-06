// The meeting in a call (calendar LiveCall, 32): green dot, title, elapsed in green, a dot separator, "até 14:15".
import QtQuick
import qs.glances.call.parts
import qs.glances.meeting.live
import qs.services.state

// Mock .f-meet-call: padding 0 14, gap 8, 14 px; no mic (Isla cannot
// mute a Meet tab).
Item {
    implicitWidth: line.implicitWidth + 28
    implicitHeight: 32

    Row {
        id: line

        x: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        LiveDot {
            anchors.verticalCenter: parent.verticalCenter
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
            text: LiveMeeting.elapsed
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.features: {
                "tnum": 1
            }
            color: Theme.success
            renderType: Theme.textRendering
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            height: 3
            radius: 1.5
            color: Theme.inkFaint
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "até " + LiveMeeting.end
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.features: {
                "tnum": 1
            }
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
