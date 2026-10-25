// The island's keys: its focus grab (which yields to the switcher and the overview, and ends them when a view starts wanting the keys), and moving the keys to `keys` while a deck layer is up, then back to the item that had them; a card over the scrim closes the layers.
import QtQuick
import Quickshell.Hyprland
import qs.services.modal
import qs.services.nixos
import qs.services.polkit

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

    // The island's window, its Deck, the item that takes the keys for the
    // deck's layers, the activity on screen, whether the island wants the
    // grab, and Keep open reopening an app (no grab meanwhile).
    required property var window
    required property var deck
    required property Item keys
    required property Item current
    property bool grabWanted: false
    property bool reopening: false

    // A view starting to want the keys (the launcher, the Control center
    // opened by a bind) ends an overlay that holds them (Modal).
    onGrabWantedChanged: if (grabWanted)
        Modal.islandWantsKeys()

    // What a click outside the island closes: the deck's layer on top,
    // else the keyboard activity.
    function dismiss() {
        if (deck.dismissLayer())
            return;
        if (current)
            (current as Activity).dismissRequested();
    }

    // A click anywhere outside the island ends the grab, which dismisses.
    // It waits while an overlay (switcher, overview) is still mapped: a
    // grab taken then loses the keyboard as the overlay unmaps (Modal),
    // and while the dialog asking for the NixOS switch's password holds
    // the island (NixSwitch.holdsIsland): a new grab would end the
    // dialog's, which cancels its request.
    readonly property HyprlandFocusGrab grab: HyprlandFocusGrab {
        windows: [deckFocus.window]
        active: deckFocus.grabWanted && !deckFocus.reopening && !Modal.overlayMapped && !NixSwitch.holdsIsland
        onCleared: deckFocus.dismiss()
    }

    // An overlay coming up takes the keyboard for good, not as one click
    // outside would: every deck layer closes, then the view under them if
    // it holds the grab itself (it wants the keys and is not kept open,
    // IslaWindow's rule), so no grab comes back and takes the keys from
    // the window the overlay picks. A banner or a kept-open app under a
    // layer stays. A card over the scrim (covers) waits under the overlay.
    readonly property Connections overlays: Connections {
        target: Modal

        function onOverlayShown() {
            const view = deckFocus.current as Activity;
            if (!deckFocus.grabWanted || view?.covers)
                return;
            while (deckFocus.deck.dismissLayer()) {}
            if (view && view.keyboard && !view.keptOpen)
                view.dismissRequested();
        }
    }

    property Item before: null

    // The polkit dialog lets the island into its grab for the NixOS
    // switch's request (PolkitWindow).
    Component.onCompleted: Polkit.registerIsland(deck.screenName, window)
    Component.onDestruction: Polkit.registerIsland(deck.screenName, null)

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
