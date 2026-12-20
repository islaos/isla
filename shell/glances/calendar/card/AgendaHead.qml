// The Agenda card's header slot: the title line revealed at 60 ms, with today's headline.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.calendar
import qs.ui
import "session/agenda-events.js" as Events

// Sized to the header; `answers` are the RSVPs given in the card, which
// the headline counts.
Item {
    id: slot

    property bool shown: false
    property bool inBubble: false
    property bool fromPanel: false
    property bool loading: false
    property var answers: ({})

    signal closeRequested

    height: head.implicitHeight

    Reveal {
        anchors.fill: parent
        shown: slot.shown
        delay: 60

        AgendaHeader {
            id: head

            width: parent.width
            inBubble: slot.inBubble
            back: slot.fromPanel
            line: Events.headline(Calendar.today, AgendaClock.now, slot.loading, slot.answers)
            onCloseRequested: slot.closeRequested()
        }
    }
}
