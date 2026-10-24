// The `isla-notifications` IPC target: clear the notifications on screen (Super+Shift+N) and open the newest one.
import QtQuick
import Quickshell.Io
import qs.services.island

// `qs -c isla ipc call isla-notifications clearActive`.
IpcHandler {
    target: "isla-notifications"

    // Every notification on screen off every island: its temporary glance
    // flies up as with a flick (the history keeps it), its ear goes back
    // (Pending keeps it) and an open banner closes as with Esc.
    function clearActive(): string {
        let cleared = 0;
        for (const d of Decks.all) {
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
        return "cleared " + cleared;
    }

    // The newest notification in the history, as a click on it: its banner
    // closes wherever it is open, then its default action runs and the
    // sending app's window is focused or launched (NotificationCenter.open).
    function invokeLatest(): string {
        const all = NotificationCenter.history;
        if (all.length === 0)
            return "no notifications";
        const n = all.reduce((a, b) => b.id > a.id ? b : a);
        const id = n.id;
        for (const d of Decks.all) {
            if (d.openView === "notification" && d.openEntry?.data?.n === n)
                d.close("action");
        }
        return NotificationCenter.open(n) + " " + id;
    }
}
