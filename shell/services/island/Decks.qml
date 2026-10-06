pragma Singleton

// Every monitor's island Deck by output name: keys and IPC act on the focused one, sync mirrors settled switches.
import QtQuick
import Quickshell
import Quickshell.Hyprland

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
}
