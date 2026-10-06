// Dev IPC (target isladevpanel): opens the panel, the notifications screen or the island settings on a monitor's deck.
import QtQuick
import Quickshell.Io
import qs.services.island

// `qs ipc call isladevpanel open DP-2 notifications` opens that view as a
// click would ("panel", "notifications" or "settings"); opening
// "notifications" while the panel is open gives it the back chevron, as
// the panel's expand button does. `close DP-2` closes the open view.
// Both return "ok", or "no deck" / "bad view".
IpcHandler {
    target: "isladevpanel"

    function open(screen: string, view: string): string {
        const d = Decks.deck(screen);
        if (!d)
            return "no deck";
        if (!["panel", "notifications", "settings"].includes(view))
            return "bad view";
        d.openScreen(view);
        return "ok";
    }

    function close(screen: string): string {
        const d = Decks.deck(screen);
        if (!d)
            return "no deck";
        d.close("ipc");
        return "ok";
    }
}
