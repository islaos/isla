// The `isla-notifications` IPC target: clear the notifications on screen (Super+Shift+N) and open the newest one.
import QtQuick
import Quickshell.Io
import qs.services.island

// `qs -c isla ipc call isla-notifications clearActive`.
IpcHandler {
    target: "isla-notifications"

    // Every notification on screen off every island (Decks).
    function clearActive(): string {
        return "cleared " + Decks.clearNotifications(); // i18n: not text
    }

    // The newest notification in the history, as a click on it: its banner
    // closes wherever it is open, then its default action runs and the
    // sending app's window is focused or launched (NotificationCenter.open).
    function invokeLatest(): string {
        const all = NotificationCenter.history;
        if (all.length === 0)
            return "no notifications"; // i18n: not text
        const n = all.reduce((a, b) => b.id > a.id ? b : a);
        const id = n.id;
        for (const d of Decks.all) {
            if (d.openView === "notification" && d.openEntry?.data?.n === n)
                d.close("action");
        }
        return NotificationCenter.open(n) + " " + id;
    }
}
