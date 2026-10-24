// Home at rest, minimal: the clock with the album art and equalizer slots while something plays, optionally the workspace number before them, the in-use dots, the muted microphone, Keep awake and Game mode marks and the agents chip.
import QtQuick
import qs.glances.agents.live
import qs.glances.agents.parts
import qs.glances.home.privacy
import qs.services.power
import qs.services.state
import qs.services.system
import qs.ui

// The mock's `.i-compact-minimal`: padding 0 16, the art slot, the clock,
// the wave slot (28 px each while music plays and Media is not in a
// bubble). With `workspaces` and `wsNumber` on, a 16 px number of the
// monitor's workspace leads, 8 px before the art, and the left padding
// drops to 10. Slack's count chip sits before the clock while its "Mention
// count in the pill" is on, and the agents chip (the star and counts)
// after the clock while Paseo agents run or wait. Right after the clock,
// 8 px on, the in-use dots while an app uses the microphone, a camera or
// the screen (HANDOFF "In-use dots"; Game mode's minimal pill keeps them).
// While the microphone is muted a 13 px mark in danger follows (HANDOFF
// "OSDs"), then 13 px dim marks while Keep awake (`coffee`) or Game mode
// (`gamepad`) is on (HANDOFF "Slice 14", "Slice 4").
Item {
    id: form

    property var monitor: null
    property bool media: false

    readonly property bool pip: IslaState.workspaces && IslaState.wsNumber
    readonly property bool slack: IslaState.slackPillCount && IslaState.slackUnread > 0
    readonly property var workspace: monitor ? monitor.activeWorkspace : null

    implicitWidth: content.implicitWidth
    implicitHeight: 32
    width: implicitWidth
    height: implicitHeight

    Row {
        id: content

        anchors.verticalCenter: parent.verticalCenter
        leftPadding: form.pip ? 10 : 16
        rightPadding: 16

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: form.pip
            width: 16
            height: 16
            radius: 8
            color: Theme.fillHover

            Text {
                anchors.centerIn: parent
                text: form.workspace ? form.workspace.id : ""
                font.family: Theme.font
                font.pixelSize: Theme.fs(11)
                font.weight: Font.Bold
                font.features: { "tnum": 1 }
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }

        Item {
            width: 8
            height: 1
            visible: form.pip
        }

        MediaSlot {
            open: form.media

            Artwork {
                anchors.verticalCenter: parent.verticalCenter
                size: 20
                source: Media.art
            }
        }

        SlackChip {
            id: chip

            visible: form.slack
        }

        Item {
            width: 8
            height: 1
            visible: chip.visible
        }

        ClockText {}

        // Its own 8 px lead slides in with it.
        InUseDots {
            anchors.verticalCenter: parent.verticalCenter
        }

        Item {
            width: 8
            height: 1
            visible: micMark.visible
        }

        Glyph {
            id: micMark

            anchors.verticalCenter: parent.verticalCenter
            visible: SystemStatus.micMuted
            size: 13
            color: Theme.danger
            text: Theme.glyph.microphoneOff
        }

        Item {
            width: 8
            height: 1
            visible: awakeMark.visible
        }

        Glyph {
            id: awakeMark

            anchors.verticalCenter: parent.verticalCenter
            visible: KeepAwake.on
            size: 13
            color: Theme.inkDim
            text: Theme.glyph.coffee
        }

        Item {
            width: 8
            height: 1
            visible: gameMark.visible
        }

        Glyph {
            id: gameMark

            anchors.verticalCenter: parent.verticalCenter
            visible: IslaState.gameMode
            size: 13
            color: Theme.inkDim
            text: Theme.glyph.gamepad
        }

        Item {
            width: 10
            height: 1
            visible: agents.visible
        }

        AgentsChip {
            id: agents

            visible: Agents.chip
        }

        MediaSlot {
            open: form.media

            Waveform {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                playing: form.media
            }
        }
    }
}
