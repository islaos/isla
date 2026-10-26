// The `isla-workshop` IPC target: the Steam Workshop page on the focused monitor, searching the words given.
import QtQuick
import Quickshell.Io
import qs.services.island
import qs.services.workshop

// `qs -c isla ipc call isla-workshop open rain` opens the page and
// searches "rain"; `open ""` keeps the last words and sort.
IpcHandler {
    target: "isla-workshop"

    function open(query: string): void {
        const words = query.trim();
        if (words !== "")
            Workshop.setQuery(words);
        ControlCenter.open(Decks.focused(), "workshop");
    }
}
