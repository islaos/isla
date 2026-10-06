pragma ComponentBehavior: Bound

// The resting pill activity: workspaces, status and time, widening for now playing and a live huddle.
import QtQuick
import qs.apps.slack.calls
import qs.services.state
import qs.services.system
import qs.ui

// Resting presentation. On the primary monitor it is Apple's compact layout:
// workspaces lead, status and time trail, and the two halves hug the ends of
// the pill with an empty middle. Elsewhere it is the minimal one: the time.
//
// While something plays, the pill widens to carry it the way Apple's does:
// the album art leads and a small equalizer trails. A Slack huddle you are
// in opens a slot after the workspaces (timer) and one before the status
// (speaker, mic), so the pill keeps its strip and its hover panel.
Activity {
    id: compact

    required property var monitor
    property bool primary: true

    readonly property int pad: 12
    readonly property int middle: 56
    // The album chip: 18 px like the brand's, centred in a 20 px cell.
    readonly property int artSize: 18
    readonly property int mediaGap: 8
    readonly property bool media: Media.playing
    // Widths the media slots settle at, so the pill springs to its final
    // size while the slots open. With workspaces the chip takes one strip
    // cell and gap (20 + 1); alone with the clock both slots are 26 (18 +
    // the 8 px gap), so the clock sits exactly in the middle.
    readonly property real artSlot: media ? (primary ? 21 : artSize + mediaGap) : 0
    readonly property real waveSlot: media ? (primary ? waveWidth + mediaGap + 2 : waveWidth + mediaGap) : 0
    readonly property real waveWidth: 18
    // Slack's mentions and direct messages waiting, while its status
    // menu's "Mention count in the pill" is on: a chip beside the clock.
    readonly property bool slack: IslaState.slackPillCount && IslaState.slackUnread > 0
    // The huddle slots, on the full layout only.
    readonly property real huddleSlots: primary ? huddleSlot.extent + huddleTail.extent : 0
    // The pointer is on the huddle's segment or controls: the hover panel
    // waits, so they stay under the pointer to be clicked.
    readonly property bool holdsHover: primary && (huddleSlot.hovered || huddleTail.hovered)
    readonly property real contentWidth: primary
        ? strip.implicitWidth + trailing.implicitWidth + middle + 2 * pad + artSlot + waveSlot + huddleSlots
        : clockText.implicitWidth + 2 * pad + 8 + artSlot + waveSlot + (slack ? minimalChip.width + 8 : 0)

    name: "compact"
    wanted: true
    fill: true
    implicitWidth: contentWidth
    implicitHeight: 32
    radius: implicitHeight / 2

    Reveal {
        anchors.fill: parent
        shown: compact.shown
        delay: 120
        outDuration: 110
        fromScale: 0.9

        Row {
            x: compact.primary ? compact.pad - 2 : Math.round((parent.width - width) / 2)
            anchors.verticalCenter: parent.verticalCenter

            MediaSlot {
                slot: compact.artSlot
                height: compact.implicitHeight

                Artwork {
                    x: compact.primary ? 1 : 0
                    anchors.verticalCenter: parent.verticalCenter
                    size: compact.artSize
                    source: Media.art
                }
            }

            Loader {
                id: strip

                anchors.verticalCenter: parent.verticalCenter
                active: compact.primary
                // An unloaded Loader keeps its last item's size; hidden, the
                // Row skips it, so the minimal pill centers the clock.
                visible: active
                sourceComponent: WorkspaceStrip {
                    monitor: compact.monitor
                }
            }

            HuddleSlot {
                id: huddleSlot

                anchors.verticalCenter: parent.verticalCenter
                height: compact.implicitHeight
                visible: compact.primary
                screenName: compact.monitor ? compact.monitor.name : ""
            }

            SlackChip {
                id: minimalChip

                visible: !compact.primary && compact.slack
            }

            Item {
                width: 8
                height: 1
                visible: minimalChip.visible
            }

            Text {
                id: clockText

                anchors.verticalCenter: parent.verticalCenter
                visible: !compact.primary
                text: Clock.time
                font.family: Theme.font
                font.pixelSize: 14
                font.weight: Font.Bold
                font.features: { "tnum": 1 }
                color: Theme.ink
                renderType: Text.NativeRendering
            }

            MediaSlot {
                visible: !compact.primary
                slot: compact.waveSlot
                height: compact.implicitHeight

                Waveform {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    playing: compact.media
                }
            }
        }

        Row {
            x: parent.width - width - compact.pad - 2
            anchors.verticalCenter: parent.verticalCenter
            visible: compact.primary

            HuddleTail {
                id: huddleTail

                anchors.verticalCenter: parent.verticalCenter
                height: compact.implicitHeight
            }

            Row {
                id: trailing

                anchors.verticalCenter: parent.verticalCenter
                spacing: 9

                SlackChip {
                    visible: compact.slack
                }

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 7

                    Glyph {
                        size: 14
                        color: SystemStatus.online ? Theme.inkDim : Theme.danger
                        text: SystemStatus.networkGlyph
                    }
                    Glyph {
                        size: 14
                        color: Theme.inkDim
                        text: SystemStatus.volumeGlyph

                        VolumeWheel {
                            margin: 8
                        }
                    }
                    Glyph {
                        size: 14
                        visible: SystemStatus.bluetoothOn
                        color: SystemStatus.bluetoothDevice ? Theme.accent : Theme.inkDim
                        text: SystemStatus.bluetoothGlyph
                    }
                    Glyph {
                        size: 13
                        visible: SystemStatus.trayItems.length > 0
                        color: SystemStatus.trayNeedsAttention ? Theme.accent : Theme.inkFaint
                        text: Theme.glyph.tray
                    }
                    Glyph {
                        size: 13
                        visible: IslaState.dnd
                        color: Theme.inkDim
                        text: Theme.glyph.bellOff
                    }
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
            }

            MediaSlot {
                slot: compact.waveSlot
                height: compact.implicitHeight

                Waveform {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    playing: compact.media
                }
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
