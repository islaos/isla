// The pill's huddle controls before the Slack chip: who speaks (green ring) and the mic toggle.
import QtQuick
import qs.apps.slack
import qs.services.state
import qs.ui

// The right half of the huddle on the resting pill, 10 px before the Slack
// chip: the speaker's picture, 20 round (the last speaker stays 2 s, then
// your own, without the ring), and the mic toggle, 22 round on the fill.
// The toggle shows what Slack last reported, never the click itself, so
// the pill cannot disagree with the call: muted is the red tint with the
// crossed microphone.
PillSlot {
    id: tail

    // The last huddle, kept while the slot closes.
    property var last: null
    readonly property var huddle: SlackCalls.huddle
    readonly property var speaker: last === null ? null : (last.speaker || last.people[0] || null)
    // The pointer is on the controls: the hover panel waits (IslaWindow),
    // so the mic stays under the pointer to be clicked.
    readonly property bool hovered: (hover.containsMouse || mic.containsMouse) && huddle !== null

    extent: huddle !== null ? row.implicitWidth + 10 : 0

    onHuddleChanged: if (huddle !== null) last = huddle

    // The controls' hover, which holds the panel; clicks pass to the mic.
    MouseArea {
        id: hover

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    Row {
        id: row

        anchors.verticalCenter: parent.verticalCenter
        spacing: 7

        CallAvatar {
            anchors.verticalCenter: parent.verticalCenter
            size: 20
            person: tail.speaker
            // Someone speaking, or held for 2 s after (SlackCalls.speakerOf).
            ring: tail.last !== null && !!tail.last.speaker && (tail.last.speaker.speaking || !tail.last.speaker.me)
        }

        Rectangle {
            readonly property bool muted: tail.last !== null && tail.last.muted

            anchors.verticalCenter: parent.verticalCenter
            width: 22
            height: 22
            radius: 11
            color: muted ? Qt.alpha(Theme.danger, mic.containsMouse ? 0.3 : 0.22) : (mic.containsMouse ? Theme.fillHover : Theme.fill)
            scale: mic.pressed ? 0.9 : 1

            Behavior on color {
                ColorAnimation {
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on scale {
                NumberAnimation {
                    duration: 140
                    easing.type: Easing.OutCubic
                }
            }

            Glyph {
                anchors.centerIn: parent
                size: 13
                color: parent.muted ? Theme.danger : Theme.ink
                text: parent.muted ? CallStyle.microphoneOff : CallStyle.microphone

                Behavior on color {
                    ColorAnimation {
                        duration: 160
                    }
                }
            }

            MouseArea {
                id: mic

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: SlackCalls.action("mute")
            }

            Accessible.role: Accessible.Button
            Accessible.name: muted ? "Unmute" : "Mute"
        }
    }
}
