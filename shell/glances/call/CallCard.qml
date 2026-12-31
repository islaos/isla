pragma ComponentBehavior: Bound

// The call card (420 x about 275): app badge, title and state, the people, and the controls; ringing or live.
import QtQuick
import qs.apps.slack
import qs.glances.call.parts
import qs.glances.kit
import qs.services.state
import qs.ui

// Mock x_call: padding 14 12 12, gap 10. Head (48): the app's 40 px tile,
// "Huddle in #plataforma" (16 bold) over "Live, 5:12" in green (or
// "Bruno is calling..." dim while it rings) and the fold chevron. The
// people on the raised group (radius 22, padding 14 6 12, four columns). Controls:
// Microphone, Camera, Share screen and Leave live; Decline, Message and
// Answer ringing. Every control presses Slack's own (SlackCalls).
GlanceCard {
    id: card

    // The ring card (the "ring" temporary glance or its ear).
    readonly property bool ringing: entry !== null && entry.key === "ring"
    readonly property var people: ringing ? (SlackCalls.invite ? [SlackCalls.invite.from] : []) : Calls.people.filter(p => p.me).concat(Calls.people.filter(p => !p.me))

    implicitHeight: column.implicitHeight + 26

    Column {
        id: column

        x: 12
        y: 14
        width: parent.width - 24
        spacing: 10

        Reveal {
            width: parent.width
            height: head.height
            shown: card.shown
            delay: 60

            LiveHead {
                id: head

                width: parent.width
                icon: Calls.icon
                title: card.ringing ? Calls.inviteWhere : Calls.heading
                sub: card.ringing ? qsTrId("glances.callCard.isCalling").arg(Calls.caller) : Calls.state === "ended" ? qsTrId("glances.callCard.endedMin").arg(Calls.endedMin) : Calls.muted ? qsTrId("glances.callCard.liveMicrophoneMuted").arg(Calls.elapsed) : qsTrId("glances.callCard.live").arg(Calls.elapsed)
                subColor: card.ringing || Calls.state === "ended" ? Theme.inkDim : Theme.success
                back: card.fromPanel
                onFold: card.closeRequested()
            }
        }

        Reveal {
            width: parent.width
            height: grid.height
            shown: card.shown
            delay: 100
            fromScale: 0.97

            Rectangle {
                id: grid

                width: parent.width
                height: people.implicitHeight + 26
                radius: 22
                color: Theme.raised

                Row {
                    id: people

                    x: 6
                    y: 14
                    Repeater {
                        model: card.people.slice(0, 4)

                        delegate: CallPerson {
                            required property var modelData

                            width: (grid.width - 12) / 4
                            person: modelData
                            speaking: !card.ringing && modelData.speaking === true
                        }
                    }
                }
            }
        }

        Reveal {
            width: parent.width
            height: controls.implicitHeight + 6
            shown: card.shown
            delay: 140
            fromScale: 0.97

            CallControls {
                id: controls

                y: 4
                width: parent.width
                ringing: card.ringing
                onEnded: card.closeRequested()
            }
        }
    }
}
