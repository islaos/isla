pragma ComponentBehavior: Bound

// The body of the Calendar card: the agenda, an accounts card or the waiting room, loaded by `kind`.
import QtQuick
import qs.apps.calendar.accounts
import qs.glances.calendar.card
import qs.glances.meeting

// `kind` is "signedOut", "connect", "blocked", "ics", "room" or anything
// else for the agenda. The card's context is passed down to whichever
// body loads; their `done` returns to the agenda through `back`.
Loader {
    id: root

    property string kind: "agenda"
    property string accountId: ""
    property bool shown: false
    property bool inBubble: false
    property bool fromPanel: false
    property var deck: null
    property var entry: null
    property string screenName: ""

    signal closeRequested
    signal accountCard(string kind, string id)
    signal back

    sourceComponent: {
        switch (kind) {
        case "signedOut":
            return connect;
        case "connect":
            return connect;
        case "blocked":
            return blocked;
        case "ics":
            return ics;
        case "room":
            return room;
        }
        return agenda;
    }

    Component {
        id: agenda

        AgendaCard {
            shown: root.shown
            inBubble: root.inBubble
            fromPanel: root.fromPanel
            deck: root.deck
            onCloseRequested: root.closeRequested()
            onAccountCard: (kind, id) => root.accountCard(kind, id)
        }
    }

    Component {
        id: connect

        ConnectCard {
            accountId: root.kind === "connect" ? root.accountId : ""
            shown: root.shown
            onDone: root.back()
        }
    }

    Component {
        id: blocked

        BlockedCard {
            accountId: root.accountId
            shown: root.shown
            onDone: root.back()
        }
    }

    Component {
        id: ics

        IcsSetup {
            accountId: root.accountId
            shown: root.shown
            onDone: root.back()
        }
    }

    Component {
        id: room

        MeetingCard {
            deck: root.deck
            entry: root.entry
            screenName: root.screenName
            inBubble: true
            shown: root.shown
            onCloseRequested: root.closeRequested()
        }
    }
}
