// The call bubble's mini: green dot, elapsed in green and the mic; the dot and "8 min" once it ended.
import QtQuick
import qs.glances.call.parts
import qs.services.state
import qs.ui

// 32 tall, gap 6, 14 px bold tabular (mock .f-mini-call).
Item {
    id: mini

    readonly property bool live: Calls.state === "live"

    implicitWidth: line.implicitWidth
    implicitHeight: 32

    Row {
        id: line

        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        LiveDot {
            anchors.verticalCenter: parent.verticalCenter
            on: mini.live
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: mini.live ? Calls.elapsed : qsTrId("glances.callMini.min").arg(Calls.endedMin)
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            font.features: {
                "tnum": 1
            }
            color: mini.live ? Theme.success : Theme.ink
            renderType: Theme.textRendering
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: mini.live
            // The mock glyph's 11 px advance at 13 px (Nerd Font's is narrower).
            width: 11
            size: 13
            color: Calls.muted ? Theme.danger : Theme.ink
            text: Calls.muted ? LiveStyle.microphoneOff : LiveStyle.microphone
        }
    }
}
