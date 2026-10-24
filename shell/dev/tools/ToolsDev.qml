// Dev only: the screen tools' results without hyprpicker or tesseract (isladevtools), for shots and frame-rate.sh.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.clipboard
import qs.services.tools
import "../../services/tools/color.js" as Color

// `isladevtools color "#FB9769"` shows the color result as a pick would,
// `text 12` the text one (0: No text found), `failed color|text` the
// failure, `busy color|text` the refusal; none copies. `copyLong 256`
// copies that many KiB of text.
Scope {
    IpcHandler {
        target: "isladevtools"

        function color(hex: string): string {
            const c = Color.parse(hex);
            if (!c)
                return "bad hex";
            ToolNotes.show(Object.assign({
                kind: "color"
            }, c), c.hex + " copied");
            return "ok";
        }
        function text(lines: int): void {
            ToolNotes.show({
                kind: "text",
                failed: false,
                lines: lines
            }, lines + " lines copied");
        }
        // `kib` KiB of numbered lines, with accents, through
        // Clipboard.copyText, as a copy of a long text would go: "copied"
        // once wl-copy holds it.
        function copyLong(kib: int): string {
            let t = "";
            for (let i = 0; t.length < kib * 1024; i++)
                t += "line " + i + " ação é você\n";
            Clipboard.copyText(t, () => console.log("isladevtools: copied " + t.length));
            return "queued " + t.length;
        }
        function busy(tool: string): void {
            ToolNotes.show({
                kind: "busy",
                tool: tool
            }, "Another screen tool is running");
        }
        function failed(kind: string): void {
            ToolNotes.show({
                kind: kind,
                failed: true,
                lines: 0
            }, "Failed");
        }
    }
}
