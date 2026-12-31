pragma Singleton

// The color picker: hyprpicker's magnifier over a frozen screen, the picked hex to the clipboard, and its result on the island with rgb and hsl to copy.
import QtQuick
import Quickshell
import qs.services.clipboard
import qs.services.core
import "color.js" as Color

// pick() runs hyprpicker once through ToolRun (one tool at a time, after
// the launcher has left the screen); nothing runs before or after it.
// Every monitor freezes (--render-inactive) under its zoom lens and a
// click picks. No result when it ends without a color and without an
// error: Escape (exit 2), or terminated (grimblast's cleanup, from text
// from a region, kills every hyprpicker; hyprpicker catches
// SIGTERM and exits 1, silent). A real failure logs "[ERR]" or
// "[CRITICAL]" on stdout, the binary is missing (127), or it died of
// another signal (over 128 but 143: a crash, a SIGKILL). Not --quiet:
// hyprpicker prints the color through its log, which --quiet silences.
Singleton {
    id: root

    function pick() {
        ToolRun.start("color", run);
    }

    function run() {
        cmd.run("hyprpicker --format=hex --no-fancy --render-inactive 2>/dev/null", [], (code, out) => { // i18n: not text
            ToolRun.finish();
            done(code, out);
        });
    }

    function done(code, out) {
        const c = Color.parse(out);
        if (c) {
            Clipboard.copyText(c.hex, () => ToolNotes.show({
                    kind: "color",
                    hex: c.hex,
                    rgb: c.rgb,
                    hsl: c.hsl
                }, qsTrId("tools.screenColor.copied").arg(c.hex)));
        } else if (code === 127 || (code > 128 && code !== 143) || /\[(ERR|CRITICAL)\]/.test(out)) {
            ToolNotes.show({
                kind: "color",
                failed: true
            }, qsTrId("tools.screenColor.couldNotPickAColor"));
        }
    }

    CommandQueue {
        id: cmd
    }
}
