// The `isla-annotate` IPC handler: Super+Shift+D's toggle on the focused monitor, an image to annotate (the screenshot notification's Edit), and the toolbar's actions (Crop's too) for scripts.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// `qs -c isla ipc call isla-annotate toggle` (modules/hyprland.conf binds
// Super+Shift+D to it); `file PATH` opens a shot. shell.qml creates it.
Scope {
    IpcHandler {
        target: "isla-annotate"

        function focusedScreen(): string {
            return Hyprland.focusedMonitor?.name ?? Quickshell.screens[0]?.name ?? "";
        }

        function open(): void {
            Annotate.open(focusedScreen(), "");
        }

        function toggle(): void {
            if (Annotate.active)
                Annotate.cancel();
            else
                Annotate.open(focusedScreen(), "");
        }

        function file(path: string): void {
            Annotate.open(focusedScreen(), path);
        }

        function cancel(): void {
            Annotate.cancel();
        }

        function undo(): void {
            Annotate.undo();
        }

        function copy(): void {
            Annotate.copy();
        }

        function done(): void {
            Annotate.done();
        }

        function freeze(): void {
            Annotate.toggleFreeze();
        }

        function tool(name: string): void {
            Annotate.setTool(name);
        }

        // Crop's frame, then Apply (its frame as it is) or Cancel.
        function crop(): void {
            Annotate.beginCrop();
        }

        function applyCrop(): void {
            Annotate.applyCrop();
        }

        function cancelCrop(): void {
            Annotate.cancelCrop();
        }

        function status(): string {
            return JSON.stringify({
                screen: Annotate.screen,
                phase: Annotate.phase,
                stage: Annotate.stage,
                tool: Annotate.tool,
                color: Annotate.colorNames[Annotate.color],
                frozen: Annotate.frozen,
                strokes: Annotate.strokes,
                pixels: Annotate.pixels,
                crop: [Annotate.crop.x, Annotate.crop.y, Annotate.crop.width, Annotate.crop.height],
                crops: Annotate.crops.length,
                file: Annotate.file
            });
        }
    }
}
