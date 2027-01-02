// Home at rest with workspaces on: today's compact pill, the workspace strip leading, status glyphs and the clock trailing, the in-use dots after it, media slots at both ends.
import QtQuick
import qs.glances.home.privacy
import qs.glances.home.rest
import qs.services.state
import qs.services.system
import qs.ui

// The mock's `.i-compact` (gestures SPEC 2.1, "rest, workspaces on"):
// padding 0 10; the art slot and WorkspaceStrip on the left, a 56 px
// middle, then Slack's and the plugins' chips, the status glyphs (9 px before the clock),
// the clock, 8 px on the in-use dots while an app uses the microphone, a
// camera or the screen (HANDOFF "In-use dots"), and the wave slot. The
// wheel over the volume glyph steps the volume. A live huddle is a glance
// of its own now, not slots here.
Item {
    id: form

    property var monitor: null
    property bool media: false

    readonly property bool slack: IslaState.slackPillCount && IslaState.slackUnread > 0

    implicitWidth: content.implicitWidth
    implicitHeight: 32
    width: implicitWidth
    height: implicitHeight

    Row {
        id: content

        anchors.verticalCenter: parent.verticalCenter
        leftPadding: 10
        rightPadding: 10

        MediaSlot {
            open: form.media && IslaState.showPlaying

            Artwork {
                anchors.verticalCenter: parent.verticalCenter
                size: 20
                source: Media.art
            }
        }

        WorkspaceStrip {
            anchors.verticalCenter: parent.verticalCenter
            monitor: form.monitor
        }

        Item {
            width: 56
            height: 1
        }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 9

            SlackChip {
                visible: form.slack
            }

            PluginChips {}

            StatusGlyphs {
                full: true
            }

            // The dots bring their own 8 px lead, sliding in with them.
            Row {
                anchors.verticalCenter: parent.verticalCenter

                ClockText {}

                InUseDots {
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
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
