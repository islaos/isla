// The `isla-system` IPC handler: Super+M's toggle of the System card on the focused island, and opening or closing it.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.island

// `qs -c isla ipc call isla-system toggle` (modules/hyprland.conf binds
// Super+M to it). shell.qml creates it.
Scope {
    IpcHandler {
        target: "isla-system"

        function toggle(): void {
            SystemActions.toggle(Decks.focused());
        }

        function open(): void {
            const d = Decks.focused();
            if (d && !(d.openView === "glance" && d.openKey === "system"))
                SystemActions.toggle(d);
        }

        function close(): void {
            const d = Decks.focused();
            if (d && d.openView === "glance" && d.openKey === "system")
                d.close("key");
        }
    }
}
