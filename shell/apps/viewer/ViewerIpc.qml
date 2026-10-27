// The `isla-viewer` IPC handler: open a picture or a video in Isla Viewer on the focused monitor (isla-open viewer, the desktop entry), close it, page it and its status.
import QtQuick
import Quickshell
import Quickshell.Io

// `qs -c isla ipc call isla-viewer open <path>` answers "opened",
// "missing" (no absolute path), "unsupported" (not a type the viewer
// opens, by its name), "unavailable" (Isla.Viewer did not load, or its
// player or bubblewrap is not installed) or "locked" (the session is);
// isla-open falls back to Chrome on anything but "opened". A file gone
// or refused by the player (Landlock missing among the reasons) still
// opens the viewer, which shows the error. shell.qml creates it.
Scope {
    IpcHandler {
        target: "isla-viewer"

        function open(path: string): string {
            return Viewer.open(path, "");
        }

        function close(): void {
            Viewer.close();
        }

        function next(): void {
            Viewer.next();
        }

        function prev(): void {
            Viewer.prev();
        }

        function status(): string {
            return JSON.stringify({
                screen: Viewer.screen,
                path: Viewer.path,
                index: Viewer.index,
                count: Viewer.entries.length,
                video: Viewer.video
            });
        }
    }
}
