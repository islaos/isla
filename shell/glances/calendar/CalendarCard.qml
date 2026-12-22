pragma ComponentBehavior: Bound

// The Calendar card: the agenda card, the accounts cards when signed out or an account needs care, the waiting room grown from the bubble.
import QtQuick
import Quickshell
import qs.glances.calendar.card
import qs.glances.kit
import qs.glances.meeting.live
import qs.services.calendar

// calendar-final SPEC 5.2 and 7: signed out the card is ConnectCard; the
// status strip's options button swaps in BlockedCard and its sign-in button
// ConnectCard waiting on that account, until they say done(). Grown from
// the bubble between T-2 and T+3 of a meeting it is the waiting room
// (SPEC 5.1.1). Width 420, radius 34, the height the shown body's.
GlanceCard {
    id: card

    // "" (the agenda), "blocked" or "connect", for `accountId`.
    property string accountView: ""
    property string accountId: ""
    readonly property string body: {
        if (Calendar.status === "signedOut")
            return "signedOut";
        if (accountView !== "")
            return accountView;
        return inBubble && LiveMeeting.alert ? "room" : "agenda"; // i18n: not text
    }
    readonly property Item item: loader.item as Item
    readonly property AgendaCard agendaCard: loader.item as AgendaCard

    implicitHeight: item ? item.implicitHeight : 120

    // Scene hooks (tools/calendar, dev only) and keyboard parity.
    function toggle(id) {
        if (agendaCard)
            agendaCard.toggle(id);
    }
    function unfold(which) {
        if (agendaCard)
            agendaCard.unfold(which);
    }
    function scrollToEnd() {
        if (agendaCard)
            agendaCard.scrollToEnd();
    }
    function rsvp(id, response) {
        if (agendaCard)
            agendaCard.rsvp(id, response);
    }
    // The strip's buttons and the scene driver: "blocked", "connect" or "ics".
    function showAccount(kind, id) {
        accountId = id;
        accountView = kind;
    }

    function back() {
        if (body === "signedOut" && Calendar.status === "signedOut")
            closeRequested();
        accountView = "";
    }

    function focusBody() {
        if (!item || !shown)
            return;
        // Runs later: the body may have been swapped out meanwhile.
        if (agendaCard && typeof agendaCard.focusKeys === "function")
            agendaCard.focusKeys();
        else if (!agendaCard)
            item.forceActiveFocus();
    }

    onShownChanged: Qt.callLater(focusBody)
    onBodyChanged: Qt.callLater(focusBody)

    CalendarBody {
        id: loader

        width: parent.width
        kind: card.body
        accountId: card.accountId
        shown: card.shown
        inBubble: card.inBubble
        fromPanel: card.fromPanel
        deck: card.deck
        entry: card.entry
        screenName: card.screenName
        onCloseRequested: card.closeRequested()
        onAccountCard: (kind, id) => card.showAccount(kind, id)
        onBack: card.back()
        onLoaded: Qt.callLater(card.focusBody)
    }

    // Lets the scene driver reach this card (ISLA_DEV=1 only).
    Loader {
        active: Quickshell.env("ISLA_DEV") === "1" // i18n: not text
        source: Quickshell.shellPath("dev/calendar/ViewHook.qml")
        onLoaded: {
            item.name = "card";
            item.screen = card.screenName;
            item.view = card;
        }
    }
}
