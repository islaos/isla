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

    // The entry on screen, kept while the card fades out.
    property var entry: null
    readonly property var def: entry ? Glances.def(entry.id) : null
    readonly property GlanceCard card: loader.item as GlanceCard

    name: "glance-card"
    priority: 50
    wanted: deck.openView === "glance"
    keyboard: true
    radius: card ? card.radius : 34
    implicitWidth: card ? card.implicitWidth : 420
    implicitHeight: card ? card.implicitHeight : 120
    onDismissRequested: deck.close("outside")

    Connections {
        target: view.deck

        // Deck.open sets openEntry before openView: catch either order.
        function onOpenEntryChanged() {
            view.take();
        }

        function onOpenViewChanged() {
            view.take();
        }
    }

    function take() {
        if (deck.openView === "glance" && deck.openEntry)
            entry = deck.openEntry;
    }

    Loader {
        id: loader

        anchors.fill: parent
        sourceComponent: view.def ? view.def.card : null
        onLoaded: {
            item.deck = view.deck;
            item.entry = Qt.binding(() => view.entry);
            item.screenName = view.screenName;
            item.shown = Qt.binding(() => view.shown);
            view.card.closeRequested.connect(() => view.deck.close("card"));
        }
    }
}
