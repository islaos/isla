// The meeting's card on the island or grown from its bubble: the waiting room, or the choice while two meetings clash.
import QtQuick
import qs.glances.kit
import qs.glances.meeting.card
import qs.glances.meeting.live
import qs.services.calendar

// calendar-final SPEC 4 and 6.1: LiveWaiting (420 x about 251) and
// LiveChoice (420 x about 339), radius 34. The choice shows in the
// conflict phase, and again from the folded count after "Decide later"
// (the mock's click on the clash count), unless the room is in its
// decline mode. In a bubble both get the chevron that closes the card.
GlanceCard {
    id: card

    readonly property bool choosing: {
        const m = LiveMeeting;
        if (m.event && m.declineId === m.event.id)
            return false;
        return m.phase === "conflict" || (m.phase === "count" && m.clash !== null);
    }

    implicitHeight: choosing ? choice.implicitHeight : room.implicitHeight

    // SPEC 6.2: Enter on the focused island joins while the waiting room
    // shows; Esc stays the deck's.
    function takeKeys() {
        if (shown)
            keys.forceActiveFocus();
    }
    function joinNow() {
        const m = LiveMeeting;
        if (choosing || !m.event || m.declineId === m.event.id)
            return;
        closeRequested();
        Calendar.join(m.event.id);
    }
    onShownChanged: Qt.callLater(takeKeys)

    Item {
        id: keys

        Keys.onReturnPressed: card.joinNow()
        Keys.onEnterPressed: card.joinNow()
        Keys.onEscapePressed: event => {
            if (card.deck)
                card.deck.pressEscape();
            else
                event.accepted = false;
        }
    }

    WaitingRoom {
        id: room

        width: parent.width
        visible: !card.choosing
        shown: card.shown && !card.choosing
        inBubble: card.inBubble
        fromPanel: card.fromPanel
        onCloseRequested: card.closeRequested()
    }

    MeetingChoice {
        id: choice

        width: parent.width
        visible: card.choosing
        shown: card.shown && card.choosing
        inBubble: card.inBubble
        fromPanel: card.fromPanel
        onCloseRequested: card.closeRequested()
    }
}
