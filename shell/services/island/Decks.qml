pragma Singleton

// Every monitor's island Deck by output name: keys and IPC act on the focused one, sync mirrors settled switches.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.state

// IslaWindow registers its Deck on creation. Typed var: the Deck lives in
// qs.pill.deck, which imports this module.
Singleton {
    id: root

    // Output name to Deck.
    property var byScreen: ({})
    readonly property var all: Object.values(byScreen)

    function register(screenName, deck) {
        byScreen = Object.assign({}, byScreen, {
            [screenName]: deck
        });
    }

    function unregister(screenName, deck) {
        if (byScreen[screenName] !== deck)
            return;
        const next = Object.assign({}, byScreen);
        delete next[screenName];
        byScreen = next;
    }

    function deck(screenName) {
        return byScreen[screenName] ?? null;
    }

    // The Deck of the Hyprland-focused monitor, else any.
    function focused() {
        const m = Hyprland.focusedMonitor;
        const d = m ? deck(m.name) : null;
        return d ?? (all.length > 0 ? all[0] : null);
    }

    // The IPC's actions on the focused island (IslaIpc).

    // Super+I: the panel, as a click on Home opens it (an app view or the
    // launcher there closes first), or closed when it is open there.
    function toggleHome() {
        const d = focused();
        if (!d)
            return;
        if (d.openView === "panel") {
            d.close("key");
            return;
        }
        if (d.appOpen)
            IslaState.closeApps("");
        d.openScreen("panel");
    }

    // Closes the open view or bubble card: back to the same glance.
    function closeOpen() {
        const d = focused();
        if (!d)
            return;
        if (d.bubbles.cardKey !== "")
            d.bubbles.closeCard();
        else
            d.close("key");
    }

    // Dismisses a temporary glance on screen, else closes.
    function dismiss() {
        const d = focused();
        d?.resolve();
        if (d && d.current && d.current.kind === "temp")
            d.temps.dismiss(d.currentKey);
        else
            closeOpen();
    }

    // The glance on screen into a bubble.
    function detach() {
        const d = focused();
        if (d) {
            d.resolve();
            d.bubbles.detach(d.currentKey);
        }
    }

    // The quick actions of the glance on screen.
    function menu() {
        const d = focused();
        if (d) {
            d.resolve();
            d.menu.show(d.currentKey, "pill");
        }
    }

    // Every notification on screen off every island (Super+Shift+N): its
    // temporary glance flies up as with a flick (the history keeps it),
    // its ear goes back (Pending keeps it) and an open banner closes as
    // with Esc. Returns how many went.
    function clearNotifications() {
        let cleared = 0;
        for (const d of all) {
            for (const e of d.temps.list.filter(x => x.id === "notification")) {
                d.temps.dismiss(e.key);
                cleared++;
            }
            for (const ear of d.bubbles.ears.filter(x => x.key.startsWith("notif:"))) {
                d.bubbles.dropEar(ear.key);
                cleared++;
            }
            if (d.openView === "notification") {
                d.close("esc");
                cleared++;
            }
        }
        return cleared;
    }
}
