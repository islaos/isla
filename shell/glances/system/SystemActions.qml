pragma Singleton

// What the System glance does: open its card on an island (Super+M toggles it) and open btop in the user's terminal.
import QtQuick
import Quickshell
import qs.services.state
import qs.services.sampler

Singleton {
    // The carousel's entry shape for the System glance, for a card opened
    // from outside the carousel (the bind, the IPC).
    readonly property var entry: ({
            key: "system",
            id: "system",
            kind: "glance",
            data: null
        })

    // Super+M: closes the card where it is open, else opens it (an app
    // view or the launcher there closes first, as Super+I does). Without
    // the sampler (helper gone, or one without it) it opens nothing: the
    // card would load forever.
    function toggle(deck) {
        if (!deck)
            return;
        if (deck.openView === "glance" && deck.openKey === "system") {
            deck.close("key");
            return;
        }
        if (!Sampler.available)
            return;
        if (deck.appOpen)
            IslaState.closeApps("");
        deck.open(entry);
    }

    // btop in the default terminal (xdg-terminal-exec, which the host
    // points at its terminal), launched like the launcher's apps.
    function openBtop() {
        IslaState.focusOrLaunch({
            command: ["xdg-terminal-exec", "btop"]
        });
    }
}
