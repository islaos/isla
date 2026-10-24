// The screen tools' IPC targets: `isla-picker` (pick a color) and `isla-ocr` (text from a region), for the binds in modules/hyprland.conf.
import QtQuick
import Quickshell
import Quickshell.Io

// `qs -c isla ipc call isla-picker pick` and `qs -c isla ipc call
// isla-ocr grab`: each returns before the pick or selection ends, and
// starts at once unless the launcher is open or another tool runs
// (ToolRun); the result shows on the focused island.
Scope {
    IpcHandler {
        target: "isla-picker"

        function pick(): void {
            ScreenColor.pick();
        }
    }

    IpcHandler {
        target: "isla-ocr"

        function grab(): void {
            ScreenText.grab();
        }
    }
}
