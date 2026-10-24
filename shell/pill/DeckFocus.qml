// Moves the island's keys to `keys` while a deck layer is up, then back to the item that had them; a card over the scrim closes the layers.
import QtQuick

// A deck layer (the menu card, a bubble card, edit mode) takes the keys from
// what had them (an app's field) and gives them back when it closes, only
// if that item is still in the app view on screen (not under the share
// picker, not an app another one replaced). The Home panel puts its keys
// back itself (ExpandedView.refocus), so only app views (canKeepOpen) are
// handled here. A card over the scrim (Activity.covers: the pairing card,
// the session countdown) takes the keys itself: the layers up as it comes
// close, so an outside click answers the card.
QtObject {
    id: deckFocus

    // The window's Deck, the item that takes the keys for the deck's
    // layers, and the activity on screen.
    required property var deck
    required property Item keys
    required property Item current

    property Item before: null

    // Later: closing edit mode changes what the island chooses from.
    onCurrentChanged: if ((current as Activity)?.covers)
        Qt.callLater(() => {
            while (deckFocus.deck.dismissLayer()) {}
        })

    function inside(item, root) {
        let up = item;
        while (up !== null && up !== root)
            up = up.parent;
        return up !== null;
    }

    function layerChanged() {
        if (deck.wantsKeyboard) {
            before = keys.Window.activeFocusItem;
            keys.forceActiveFocus();
            return;
        }
        const item = before;
        before = null;
        // Later, so the Esc that closed the layer does not reach the app
        // too; and only into the activity on screen then: another app or
        // the launcher that came up meanwhile keeps the keys.
        Qt.callLater(() => {
            const app = deckFocus.current as Activity;
            if (item !== null && app !== null && app.canKeepOpen && deckFocus.inside(item, app))
                item.forceActiveFocus();
        });
    }

    readonly property Connections watch: Connections {
        target: deckFocus.deck

        function onWantsKeyboardChanged() {
            deckFocus.layerChanged();
        }
    }
}
