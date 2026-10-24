// The `isla-wallhaven` IPC target: the Wallhaven page on the focused monitor, searching the words given (Super+Alt+W gives none).
import QtQuick
import Quickshell.Io
import qs.services.island
import qs.services.wallhaven

// `qs -c isla ipc call isla-wallhaven open ocean` opens the page and
// searches "ocean"; `open ""` keeps the last words and filters (the page
// searches on show only when they changed, or nothing was found yet).
// Set as wallpaper then aims at every output.
IpcHandler {
    target: "isla-wallhaven"

    function open(query: string): void {
        const words = query.trim();
        if (words !== "" && words !== Wallhaven.filters.query) {
            Wallhaven.filters.query = words;
            Wallhaven.search();
        }
        ControlCenter.open(Decks.focused(), "wallhaven");
    }
}
