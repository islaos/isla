// The call live glance's row: green dot, title, elapsed, speaking wave and mic (32), or the ended note (40).
import QtQuick
import qs.apps.slack
import qs.glances.call.parts
import qs.glances.kit
import qs.services.state
import qs.ui

// Live (SPEC 5, live Call): 32 tall, padding 0 14, gap 8, 14 px:
// the green dot with its halo, the title bold, the elapsed time in green,
// the speaking wave and the mic button (24, red and crossed when muted;
// a click mutes through Slack). Ended: "Call ended, 8 min", 40
// tall, radius 20, for the 2.6 s note.
GlanceRow {
    id: row

    readonly property bool ended: Calls.state === "ended"

    implicitWidth: ended ? note.implicitWidth : live.implicitWidth + 28 - 6
    implicitHeight: ended ? 40 : 32

    EndedNote {
        id: note

        anchors.centerIn: parent
        visible: row.ended
        glyph: LiveStyle.hangup
        tint: Theme.inkDim
        title: qsTrId("glances.callRow.callEnded")
        minutes: Calls.endedMin
    }

    Row {
        id: live

        x: 14
        anchors.verticalCenter: parent.verticalCenter
        visible: !row.ended
        spacing: 8

        LiveDot {
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Calls.title
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Calls.elapsed
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.features: {
                "tnum": 1
            }
            color: Theme.success
            renderType: Theme.textRendering
        }
        Waveform {
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: 12
            playing: Calls.speaking
            color: Theme.success
        }
        MicButton {
            anchors.verticalCenter: parent.verticalCenter
            muted: Calls.muted
            onClicked: SlackCalls.action("mute")
        }
    }
}
