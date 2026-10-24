// The scratchpad's IPC target `isla-notes`: toggle (Super+N), open and close its card on the focused island.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.island

// `qs -c isla ipc call isla-notes toggle`. shell.qml creates it.
Scope {
    IpcHandler {
        target: "isla-notes"

        function toggle(): void {
            NotesActions.toggle(Decks.focused());
        }

        function open(): void {
            NotesActions.open(Decks.focused());
        }

        function close(): void {
            const d = Decks.focused();
            if (NotesActions.isOpen(d))
                d.close("key");
        }
    }
}
