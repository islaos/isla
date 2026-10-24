pragma Singleton

// What opens the Scratchpad: its card on an island, toggled by Super+N, the launcher and the `isla-notes` IPC.
import QtQuick
import Quickshell
import qs.services.state

Singleton {
    // The carousel's entry shape for the Scratchpad, for a card opened from
    // outside the carousel (the bind, the launcher, the IPC).
    readonly property var entry: ({
            key: "notes",
            id: "notes",
            kind: "glance",
            data: null
        })

    function isOpen(deck) {
        return deck !== null && deck.openView === "glance" && deck.openKey === "notes";
    }

    // Opens the card (an app view or the launcher there closes first, as
    // Super+I does).
    function open(deck) {
        if (!deck || isOpen(deck))
            return;
        if (deck.appOpen)
            IslaState.closeApps("");
        deck.open(entry);
    }

    // Closes the card where it is open, else opens it.
    function toggle(deck) {
        if (isOpen(deck))
            deck.close("key");
        else
            open(deck);
    }
}
