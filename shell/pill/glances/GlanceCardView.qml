// The open view of a glance: its card on the island, sized by the card, closing back to the same glance.
import QtQuick
import qs.glances
import qs.glances.kit
import qs.pill

// A click (or Enter, Super+Alt+Down) on a glance opens its card here,
// priority 50 like the panel: the pill springs to the card with the
// growing pairs and closes to the same glance with the shrinking ones. A
// keyboard activity: Esc and a click outside the island close it.
Activity {
    id: view

    required property var deck
    required property string screenName

    // The entry on screen, kept while the card fades out, whether the
    // panel or the Control center opened it, and its head's back label.
    property var entry: null
    property bool fromPanel: false
    property string returnView: ""
    readonly property string backLabel: deck.hub.labelFor(returnView)
    readonly property var def: entry ? Glances.def(entry.id) : null
    readonly property GlanceCard card: loader.item as GlanceCard

    name: "glance-card" // i18n: not text
    priority: 50
    wanted: deck.openView === "glance"
    keyboard: true
    radius: card ? card.radius : 34
    implicitWidth: card ? card.implicitWidth : 420
    implicitHeight: card ? card.implicitHeight : 120
    onDismissRequested: deck.close("outside")
    // Esc from inside the card (a card or its loader may hold the focus
    // rather than the window's keys item): the deck's top layer, else the
    // card closes (back to the panel when it came from there). Cards with
    // their own Esc take it first.
    Keys.onEscapePressed: deck.pressEscape()

    // Takes the deck's open entry while a glance card is open; the last
    // one stays while the card fades out. Deck.open() sets the entry
    // before the view, so both changes call it.
    function take() {
        if (deck.openView === "glance" && deck.openEntry) {
            entry = deck.openEntry;
            fromPanel = deck.fromPanel;
            returnView = deck.hub.returnTo;
        }
    }

    Connections {
        target: view.deck

        function onOpenEntryChanged() {
            view.take();
        }

        function onOpenViewChanged() {
            view.take();
        }
    }

    PushClose {
        id: push

        anchors.fill: parent
        deck: view.deck
    }

    Loader {
        id: loader

        anchors.fill: parent
        transform: Translate {
            y: push.stretch
        }
        sourceComponent: view.def ? view.def.card : null
        onLoaded: {
            item.deck = view.deck;
            item.entry = Qt.binding(() => view.entry);
            item.screenName = view.screenName;
            item.shown = Qt.binding(() => view.shown);
            item.fromPanel = Qt.binding(() => view.fromPanel);
            item.backLabel = Qt.binding(() => view.backLabel);
            view.card.closeRequested.connect(() => view.deck.close("card"));
        }
    }
}
