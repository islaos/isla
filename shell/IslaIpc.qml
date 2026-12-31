// The `isla` IPC handler: every command the binds, isla-open, isla-demo and isla-share-picker send to the island.
import QtQuick
import qs.ipc
import qs.services.island
import Quickshell

// `qs -p <dir> ipc call isla toggleLauncher`. Quickshell takes one handler
// per target, so the island's commands all live here; shell.qml creates
// it with the islands it reaches for Keep open. The islands sit on a
// Scope around the handler: Quickshell exposes every property of an
// IpcHandler over IPC, and a list of windows cannot cross it.
Scope {
    id: ipc

    // The per-monitor islands (shell.qml's Variants of IslaWindow).
    required property var windows

    IpcWork {
        // Keep open (pill/KeepOpen) for the app on the focused monitor's
        // island: kept open, a click outside no longer closes it. Prints
        // "on", "off" or "no app" (nothing there can be kept open).
        function toggleKeepOpen(): string {
            const d = Decks.focused();
            const w = d ? ipc.windows.instances.find(i => i.screenName === d.screenName) : null;
            return w && w.toggleKeepOpen() ? (w.keptOpen ? "on" : "off") : "no app"; // i18n: not text
        }
    }
}
