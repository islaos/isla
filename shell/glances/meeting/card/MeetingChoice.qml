pragma ComponentBehavior: Bound

// The calendar's choice between two meetings at once (LiveChoice, 420 x about 339): two option cards and the foot.
import QtQuick
import qs.glances.call.parts
import qs.glances.meeting.live
import qs.services.calendar
import qs.services.state
import qs.ui

// The mock's x_meet_conflict: the head (danger calendar tile, "2 reuniões
// às 14:00", "Escolha uma e a outra recebe o Não vou", the countdown),
// the two options side by side (gap 8; Ir nesta keeps that one), then
// "Os dois: trocar às <end of the first>" and "Decidir depois" (ghost).
// Every choice goes through Calendar.choose and closes the card.
Item {
    id: choice

    property bool shown: false

    signal closeRequested

    readonly property var options: LiveMeeting.options

    implicitHeight: column.implicitHeight + 28

    function pick(id) {
        closeRequested();
        Calendar.choose(id);
    }

    Column {
        id: column

        x: 14
        y: 14
        width: parent.width - 28
        spacing: 12

        Reveal {
            width: parent.width
            height: 44
            shown: choice.shown
            delay: 60

            RoomHead {
                width: parent.width
                glyph: LiveStyle.calendarAlert
                tone: Theme.danger
                tint: 0.16
                title: "2 reuniões às " + LiveMeeting.start
                sub: "Escolha uma e a outra recebe o Não vou"
                count: LiveStyle.clockText(Math.max(0, LiveMeeting.lead))
                countLabel: "para começar"
                onFold: choice.closeRequested()
            }
        }

        Row {
            width: parent.width
            spacing: 8

            Repeater {
                model: choice.options.slice(0, 2)

                delegate: Reveal {
                    id: slot

                    required property var modelData
                    required property int index

                    width: (column.width - 8) / 2
                    height: card.implicitHeight
                    shown: choice.shown
                    delay: 110 + 30 * index
                    fromScale: 0.97

                    OptionCard {
                        id: card

                        width: parent.width
                        event: slot.modelData
                        onPicked: choice.pick(slot.modelData.id)
                    }
                }
            }
        }

        Reveal {
            width: parent.width
            height: 34
            shown: choice.shown
            delay: 180
            fromScale: 0.97

            Row {
                width: parent.width
                spacing: 6

                PillButton {
                    width: (parent.width - 6) / 2
                    glyph: LiveStyle.swap
                    label: "Os dois: trocar às " + (choice.options.length > 0 ? LiveStyle.hm(choice.options[0].end) : "")
                    onClicked: choice.pick("both")
                }
                PillButton {
                    width: (parent.width - 6) / 2
                    look: "ghost"
                    glyph: LiveStyle.clockOutline
                    label: "Decidir depois"
                    onClicked: choice.pick("later")
                }
            }
        }
    }
}
