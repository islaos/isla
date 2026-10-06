// The calendar's waiting room (LiveWaiting, 420 x about 251): head with the countdown, the room block, Entrar, Adiar 1 min, Não vou.
import QtQuick
import qs.glances.call.parts
import qs.glances.meeting.live
import qs.services.calendar
import qs.services.state
import qs.ui

// calendar-final SPEC 6.1 and the mock's x_meet: padding 14, gap 12.
// The count reads "1:48 para começar", "0:42 começou há" (danger past
// T+3, blinking at T0) or "12:04 na chamada". Actions 44 tall, gap 6:
// Entrar (accent, flex 1, pulsing from T0 to T+3), Adiar 1 min, Não vou
// (ghost). Each answer closes the card (back to the pill or the bubble).
Item {
    id: room

    property bool shown: false

    signal closeRequested

    readonly property var event: LiveMeeting.event
    readonly property string phase: LiveMeeting.phase
    readonly property real lead: LiveMeeting.lead

    implicitHeight: column.implicitHeight + 28

    Column {
        id: column

        x: 14
        y: 14
        width: parent.width - 28
        spacing: 12

        Reveal {
            width: parent.width
            height: head.implicitHeight
            shown: room.shown
            delay: 60

            RoomHead {
                id: head

                width: parent.width
                glyph: LiveStyle.video
                tone: LiveMeeting.tone
                title: room.event ? room.event.title : ""
                sub: [LiveMeeting.app, room.event && room.event.organizer ? room.event.organizer.name + " organiza" : "", room.event ? room.event.calendar ?? "" : ""].filter(s => s !== "").join(", ")
                count: room.phase === "call" ? LiveMeeting.elapsed : LiveStyle.clockText(room.lead)
                countLabel: room.phase === "call" ? "na chamada" : room.lead > 0 ? "para começar" : "começou há"
                late: room.phase !== "call" && room.lead < -179
                blinking: room.phase === "start"
                onFold: room.closeRequested()
            }
        }

        Reveal {
            width: parent.width
            height: block.implicitHeight
            shown: room.shown
            delay: 110
            fromScale: 0.97

            RoomBlock {
                id: block

                width: parent.width
            }
        }

        Reveal {
            width: parent.width
            height: 44
            shown: room.shown
            delay: 160
            fromScale: 0.97

            Row {
                width: parent.width
                spacing: 6

                JoinButton {
                    width: parent.width - snooze.width - skip.width - 12
                    height: 44
                    fontSize: 15
                    glyphSize: 19
                    pulsing: room.phase !== "call" && room.lead <= 0 && room.lead > -180
                    onClicked: room.answer(() => Calendar.join(room.event.id))
                }
                PillButton {
                    id: snooze

                    height: 44
                    pad: 16
                    label: "Adiar 1 min"
                    onClicked: room.answer(() => Calendar.snooze(room.event.id, 1))
                }
                PillButton {
                    id: skip

                    height: 44
                    pad: 16
                    look: "ghost"
                    label: "Não vou"
                    onClicked: room.answer(() => Calendar.decline(room.event.id))
                }
            }
        }
    }

    function answer(run) {
        closeRequested();
        if (event)
            run();
    }
}
