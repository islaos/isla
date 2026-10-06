// The tucked incoming huddle: a 32 tall ringing pill with the caller's picture, rocking headphones, first name, mini buttons.
import QtQuick
import qs.apps.slack
import qs.apps.slack.calls
import qs.services.state
import qs.ui

// The invite once tucked: a 32 tall row (padding 0 5 0 6) with the
// caller's picture 22 round in one halo, green headphones rocking +/-14
// degrees for the first 0.55 s of every 1.4 s, the first name 13 bold, a
// gap of at least 56, and the 24 round Decline and Join 5 apart. The
// activity keeps it at least 340 wide, about the resting pill's width.
Item {
    id: ring

    property bool shown: false
    property var person: null
    property string caller

    implicitWidth: 6 + lead.implicitWidth + 56 + buttons.implicitWidth + 5

    Reveal {
        anchors.fill: parent
        shown: ring.shown
        delay: 120
        fromScale: 0.9

        Row {
            id: lead

            x: 6
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            CallAvatar {
                anchors.verticalCenter: parent.verticalCenter
                size: 22
                ring: true
                breathing: false
                ringWidth: 1.5
                halos: 1
                haloInset: 3
                person: ring.person
            }
            // 2 px more room before it than the row's spacing.
            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: bell.implicitWidth + 2
                height: bell.implicitHeight

                Glyph {
                    id: bell

                    x: 2
                    size: 15
                    color: CallStyle.green
                    text: CallStyle.headphones

                    SequentialAnimation on rotation {
                        running: ring.shown
                        loops: Animation.Infinite

                        Rock {
                            to: 14
                        }
                        Rock {
                            to: -14
                        }
                        Rock {
                            to: 10
                        }
                        Rock {
                            to: -6
                        }
                        Rock {
                            to: 0
                        }
                        PauseAnimation {
                            duration: 840
                        }
                    }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: ring.caller
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: 13
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Text.NativeRendering
            }
        }

        Row {
            id: buttons

            x: parent.width - 5 - width
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5

            RingButton {
                diameter: 24
                glyphSize: 13
                face: Theme.danger
                glyph: CallStyle.hangup
                label: "Decline"
                onClicked: SlackCalls.action("decline")
            }
            RingButton {
                diameter: 24
                glyphSize: 13
                face: CallStyle.green
                ink: CallStyle.joinInk
                glyph: CallStyle.headphones
                label: "Join"
                onClicked: SlackCalls.action("join")
            }
        }
    }

    component Rock: NumberAnimation {
        duration: 112
        easing.type: Easing.InOutSine
    }
}
