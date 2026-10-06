// The meeting's card on the island or grown from its bubble: the waiting room, or the choice while two meetings clash.
import QtQuick
import qs.glances.kit
import qs.glances.meeting.card
import qs.glances.meeting.live

// gestures SPEC 2.2: Reunião opens LiveWaiting (420 x about 251), the
// conflict LiveChoice (420 x about 339); radius 34.
GlanceCard {
    id: card

    readonly property bool choosing: LiveMeeting.phase === "conflict"

    implicitHeight: choosing ? choice.implicitHeight : room.implicitHeight

    WaitingRoom {
        id: room

        width: parent.width
        visible: !card.choosing
        shown: card.shown && !card.choosing
        onCloseRequested: card.closeRequested()
    }

    MeetingChoice {
        id: choice

        width: parent.width
        visible: card.choosing
        shown: card.shown && card.choosing
        onCloseRequested: card.closeRequested()
    }
}
