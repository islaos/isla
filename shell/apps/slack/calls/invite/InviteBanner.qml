// The full incoming huddle: the caller's picture in pulsing rings, name, "Huddle in #channel", Decline and Join.
import QtQuick
import qs.apps.slack
import qs.apps.slack.calls
import qs.services.state
import qs.ui

// The invite at full size, 440 x 76 (NotificationView's metrics): the
// caller's picture 48 round with the green ring and two halos, the name
// 15 bold over "Huddle in #channel" 13 dim with green headphones, and the
// 44 round Decline and Join buttons 10 apart. The parts settle in a
// stagger after the pill grows (60, 90, 130, 160 ms).
Item {
    id: banner

    property bool shown: false
    // The caller ({name, avatar}), their name and the channel ("#x" or "").
    property var person: null
    property string caller
    property string channel

    // Larger than the picture, so the halos are not cut while it blurs in.
    Reveal {
        shown: banner.shown
        delay: 60
        fromScale: 0.9
        x: 18 - 20
        y: 14 - 20
        width: 88
        height: 88

        CallAvatar {
            anchors.centerIn: parent
            size: 48
            gap: 2
            ring: true
            breathing: false
            halos: 2
            person: banner.person
        }
    }

    Reveal {
        shown: banner.shown
        delay: 90
        x: 80
        y: 0
        width: decline.x - 14 - x
        height: banner.height

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            spacing: 3

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: banner.caller
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: 15
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Text.NativeRendering
            }
            Row {
                spacing: 5

                Glyph {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 13
                    color: CallStyle.green
                    text: CallStyle.headphones
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: banner.channel !== "" ? "Huddle in " + banner.channel : "Huddle"
                    textFormat: Text.PlainText
                    font.family: Theme.font
                    font.pixelSize: 13
                    color: Theme.inkDim
                    renderType: Text.NativeRendering
                }
            }
        }
    }

    Reveal {
        id: decline

        shown: banner.shown
        delay: 130
        fromScale: 0.8
        x: join.x - 10 - width
        y: 16
        width: 44
        height: 44

        RingButton {
            face: Theme.danger
            glyph: CallStyle.hangup
            label: "Decline"
            onClicked: SlackCalls.action("decline")
        }
    }

    Reveal {
        id: join

        shown: banner.shown
        delay: 160
        fromScale: 0.8
        x: banner.width - 16 - width
        y: 16
        width: 44
        height: 44

        RingButton {
            face: CallStyle.green
            ink: CallStyle.joinInk
            glyph: CallStyle.headphones
            label: "Join"
            onClicked: SlackCalls.action("join")
        }
    }
}
