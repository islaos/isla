pragma ComponentBehavior: Bound

// The Agenda card's body: status strips, header, all-day chips, today and tomorrow in the list box (or the empty day), the footer, and its keys.
import QtQuick
import qs.glances.calendar.card.list
import qs.glances.calendar.widgets
import qs.glances.parts
import qs.services.calendar
import qs.ui
import "agenda-model.js" as Model

// 420 wide, padding 16 12 12, gap 10; the height follows the content up
// to 700, then only the list box scrolls. The host owns the radius (34).
// Reveal stagger: strips 40, header 60, chips 90, list 120, footer 160 ms.
// Keys (once focusKeys() gave it focus): Up/Down focus a row, Enter opens
// it, J joins, N new event, A the agenda, Esc the deck's.
FocusScope {
    id: card

    property bool shown: false
    property bool inBubble: false
    property bool fromPanel: false
    property var deck: null

    signal closeRequested
    signal accountCard(string kind, string accountId)

    readonly property int maxHeight: 700
    readonly property bool loading: Calendar.status === "loading"
    // All day and long (8 h or more) events: the chips under the header.
    readonly property var allDay: loading ? [] : Calendar.today.filter(e => e.allDay || e.long)
    readonly property bool empty: !loading && Calendar.today.length === 0
    readonly property var strips: {
        const n = Calendar.notice;
        const out = [];
        if (Calendar.status === "offline" || (n && n.kind === "offline"))
            out.push("offline");
        if (n && ["reauth", "blocked", "ics"].indexOf(n.kind) >= 0)
            out.push(n.kind);
        return out;
    }
    // Everything but the list box, gaps and padding included.
    readonly property real fixedHeight: 16 + 12 + headSlot.height + 10 + footSlot.height + (stripSlot.visible ? stripSlot.height + 10 : 0) + (chipSlot.visible ? chipSlot.height + 10 : 0)

    function focusKeys() {
        keys.forceActiveFocus();
    }
    // Opens or closes a row's peek, as a click does.
    function toggle(eventId) {
        session.toggle(eventId);
    }
    // "past", "later" or "tomorrow": unfolds that line.
    function unfold(which) {
        session.unfold(which);
    }
    function scrollToEnd() {
        list.scrollToEnd();
    }
    // As the peek's Yes / Maybe / No.
    function rsvp(eventId, response) {
        session.answer(eventId, response);
    }

    implicitWidth: 420
    implicitHeight: Math.min(maxHeight, column.implicitHeight + 28)

    onShownChanged: if (shown)
        session.reset()

    AgendaSession {
        id: session

        onRevealRequested: (id, later) => list.reveal(id, later)
    }

    Item {
        id: keys

        focus: true
        Keys.onPressed: event => event.accepted = session.key(event.key, event.modifiers, card.deck)
    }

    Column {
        id: column

        x: 12
        y: 16
        width: parent.width - 24
        spacing: 10

        Section {
            id: stripSlot

            visible: card.strips.length > 0
            shown: card.shown
            delay: 40

            Column {
                width: parent.width
                spacing: 6

                Repeater {
                    model: card.strips

                    delegate: StatusStrip {
                        required property string modelData

                        kind: modelData
                        onAccountCard: (kind, accountId) => card.accountCard(kind, accountId)
                    }
                }
            }
        }

        Item {
            id: headSlot

            width: parent.width
            height: head.implicitHeight

            Reveal {
                anchors.fill: parent
                shown: card.shown
                delay: 60

                AgendaHeader {
                    id: head

                    width: parent.width
                    inBubble: card.inBubble
                    back: card.fromPanel
                    line: Model.headline(Calendar.today, AgendaClock.now, card.loading, session.answers)
                    onCloseRequested: card.closeRequested()
                }
            }
        }

        Section {
            id: chipSlot

            visible: card.allDay.length > 0
            shown: card.shown
            delay: 90

            AllDayChips {
                width: parent.width
                events: card.allDay
            }
        }

        Section {
            shown: card.shown
            delay: 120
            implicitHeight: card.empty ? free.implicitHeight : Math.min(list.implicitHeight, Math.max(0, card.maxHeight - card.fixedHeight))

            EmptyDay {
                id: free

                visible: card.empty
                width: parent.width
            }
            AgendaList {
                id: list

                visible: !card.empty
                width: parent.width
                height: parent.height
                items: session.view.items
                focusId: session.focusId
                focusShown: session.focusShown
                onToggled: id => session.toggle(id)
                onUnfolded: which => session.unfold(which)
                onAnswered: (id, response) => session.answer(id, response)
            }
        }

        Section {
            id: footSlot

            shown: card.shown
            delay: 160

            AgendaFooter {
                width: parent.width
                empty: card.empty
            }
        }
    }
}
