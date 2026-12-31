// The `isla-capture` IPC handler: Print's bar on the focused monitor (open, toggled), the direct shots of Shift+Print and Alt+Print, cancel and status.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.annotate

// `qs -c isla ipc call isla-capture open screenshot` ("record" opens it on
// Record, "text" on Text from a region) closes the bar when it is open,
// on any step; `shot monitor` and `shot window` (the active window) save
// at once. The binds send the same words as Hyprland's custom event
// (Capture.command), so no process starts per press. shell.qml creates
// it.
Scope {
    IpcHandler {
        target: "isla-capture"

        function open(what: string): void {
            Capture.command("open " + what); // i18n: not text
        }

        function shot(what: string): void {
            Capture.command("shot " + what); // i18n: not text
        }

        function cancel(): void {
            if (Capture.active)
                Annotate.cancel();
        }

        function status(): string {
            return JSON.stringify({
                active: Capture.active,
                stage: Annotate.stage,
                phase: Annotate.phase,
                mode: Capture.mode,
                target: Capture.target,
                step: Capture.phase,
                left: Capture.left,
                menu: Capture.menu,
                windows: Capture.windows.length,
                region: [Capture.region.x, Capture.region.y, Capture.region.width, Capture.region.height]
            });
        }
    }
}
