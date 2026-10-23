pragma Singleton

// Opens the Control center screen on an island at a page (Super+C, the IPC, the panel's status buttons).
import QtQuick
import Quickshell
import qs.services.state

// The deck only knows the open view ("control"); the page travels here.
// open() raises the screen first, so a caller inside deck.hub.run marks it
// opened from the panel, then asks that island's ControlView for the page
// (`requested`). A page the Control center does not have yet opens its
// front.
Singleton {
    id: root

    signal requested(string screenName, string page)

    function open(deck, page) {
        if (!deck)
            return;
        // An app view or the launcher there would hide the screen behind
        // it: closed first, as Super+I does.
        if (deck.appOpen)
            IslaState.closeApps("");
        if (deck.openView !== "control")
            deck.openScreen("control");
        requested(deck.screenName, page || "front");
    }

    // Super+C: closes the screen where it is open (all the way, even when
    // the panel opened it), else opens its front.
    function toggle(deck) {
        if (!deck)
            return;
        if (deck.openView === "control")
            deck.close("toggle");
        else
            open(deck, "front");
    }
}
