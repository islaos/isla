// Isla's palette writer: renders every recolored app's file from the palette and applies Hyprland's borders and GTK's mode live.
import QtQuick
import Quickshell
import Quickshell.Io
import "templates.js" as Templates

// Writes only while `enabled` (Isla owns the palette) and the palette is
// whole; a change waits 150 ms so a burst (a source and its palette, a
// mode flip) writes once, and identical output is never rewritten. The
// files and the live steps are write-palette.sh's.
Scope {
    id: writer

    property bool enabled: false
    // One mode of the palette (palettes.js), null while unknown.
    property var roles: null
    // Target id to bool (templates.js targets).
    property var targets: ({})

    readonly property var args: {
        if (!enabled || !roles)
            return [];
        const out = [roles.mode];
        if (targets.hyprland) {
            const b = Templates.borders(roles);
            out.push(b.active, b.inactive);
        } else {
            out.push("", "");
        }
        out.push(targets.gtk ? "1" : "0");
        for (const f of Templates.files(roles, targets))
            out.push(f.path, f.text);
        return out;
    }
    property string written: ""

    // Runs the writer again with the same files (left alone when
    // unchanged), which re-applies the live part: Hyprland's borders and
    // GTK's dconf keys, after something else reset them.
    function reapply() {
        if (args.length === 0)
            return false;
        written = "";
        debounce.restart();
        return true;
    }

    onArgsChanged: {
        if (args.length > 0 && JSON.stringify(args) !== written)
            debounce.restart();
    }

    Timer {
        id: debounce

        interval: 150
        onTriggered: {
            if (run.running) {
                restart();
                return;
            }
            writer.written = JSON.stringify(writer.args);
            run.command = ["bash", Qt.resolvedUrl("write-palette.sh").toString().replace(/^file:\/\//, "")].concat(writer.args);
            run.running = true;
        }
    }

    Process {
        id: run

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "")
                    console.warn("isla palette:", text.trim()); // i18n: not text
            }
        }
    }
}
