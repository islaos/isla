// Início at rest: the minimal pill, the clock with the album art and equalizer slots while something plays.
import QtQuick
import qs.services.state
import qs.services.system
import qs.ui

// The clock alone, centred; while something plays the art opens before it
// and a small equalizer after it, both 26 px slots (18 + the 8 px gap) so
// the clock stays in the middle. Slack's count chip sits beside the clock
// while its "Mention count in the pill" is on.
Item {
    id: form

    property var monitor: null

    readonly property int pad: 12
    readonly property int artSize: 18
    readonly property int mediaGap: 8
    readonly property bool media: Media.playing
    readonly property real artSlot: media ? artSize + mediaGap : 0
    readonly property real waveSlot: media ? 18 + mediaGap : 0
    readonly property bool slack: IslaState.slackPillCount && IslaState.slackUnread > 0

    implicitWidth: content.implicitWidth + 2 * pad + 8
    implicitHeight: 32
    width: implicitWidth
    height: implicitHeight

    Row {
        id: content

        anchors.centerIn: parent

        MediaSlot {
            slot: form.artSlot
            height: form.implicitHeight

            Artwork {
                anchors.verticalCenter: parent.verticalCenter
                size: form.artSize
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

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Clock.time
            font.family: Theme.font
            font.pixelSize: 14
            font.weight: Font.Bold
            font.features: { "tnum": 1 }
            color: Theme.ink
            renderType: Text.NativeRendering
        }

        MediaSlot {
            slot: form.waveSlot
            height: form.implicitHeight

            Waveform {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                playing: form.media
            }
        }
    }

    // Opens to `slot` pixels and fades its content in, so media slides into
    // the pill instead of popping.
    component MediaSlot: Item {
        property real slot: 0

        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        width: slot
        clip: true
        opacity: slot > 0 ? 1 : 0

        Behavior on width {
            NumberAnimation {
                duration: 320
                easing.type: Easing.OutCubic
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: 240
                easing.type: Easing.OutCubic
            }
        }
    }
}
