pragma Singleton

// The keyboard layouts in Hyprland's order (input:kb_layout and kb_variant) with their names, moving one up at runtime, and the order kept in Isla's state and put back after a start or a Hyprland reload.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.services.power
import qs.services.state
import "layouts.js" as Words

// Hyprland takes `hl.config({ input = { kb_layout = ... } })` at runtime (its keyboards get
// the new keymap, the first layout active), so the order is runtime plus
// state.json's `kbLayouts` and `kbVariants`: restore() applies them when
// the island starts and after each `configreloaded`, as long as Nix still
// lists the same layouts (else the saved order is dropped, Nix wins). The
// names come from xkeyboard-config's evdev.lst (ISLA_XKB_RULES); without
// it a layout shows its code. refresh() reads them when the Keyboard
// section opens; nothing runs otherwise.
Singleton {
    id: root

    readonly property string rules: Quickshell.env("ISLA_XKB_RULES") ?? "" // i18n: not text
    // [{ code, variant, name }], in order.
    property var layouts: []
    property var names: ({})
    property bool loaded: false
    // The main keyboard's keymap name as read with the layouts: a new
    // order switches it to the first layout, which Hyprland does not
    // announce as a layout change.
    property string activeName: ""
    // The island started it (shell.qml) and state.json is read.
    property bool started: false
    readonly property bool ready: started && IslaState.file.settled

    onReadyChanged: if (ready)
        restore()

    function start() {
        started = true;
    }

    function refresh(then) {
        reader.then = then ?? null;
        reader.running = true;
    }

    // Layout `i` one place up (the first one is the default at login).
    function moveUp(i) {
        if (i <= 0 || i >= layouts.length)
            return;
        const next = layouts.slice();
        next.splice(i - 1, 2, layouts[i], layouts[i - 1]);
        apply(next);
        IslaState.setIslandPref("kbLayouts", Words.join(next, "code"));
        IslaState.setIslandPref("kbVariants", Words.join(next, "variant"));
    }

    function apply(list) {
        layouts = list;
        hyprctl.set(["input:kb_layout", "input:kb_variant"], [Words.join(list, "code"), Words.join(list, "variant")], () => root.refresh());
    }

    // The saved order over Hyprland's own, when both list the same layouts.
    function restore() {
        const saved = IslaState.saved.kbLayouts;
        if (saved === "")
            return;
        refresh(() => {
            const wanted = Words.parse(saved, IslaState.saved.kbVariants, root.names);
            const verdict = Words.compare(wanted, root.layouts);
            if (verdict === "other") {
                IslaState.setIslandPref("kbLayouts", "");
                IslaState.setIslandPref("kbVariants", "");
            } else if (verdict === "reordered") {
                root.apply(wanted);
            }
        });
    }

    Hyprctl {
        id: hyprctl
    }

    Process {
        id: reader

        property var then: null

        command: ["sh", "-c", "hyprctl -j getoption input:kb_layout; printf '\\036'; hyprctl -j getoption input:kb_variant; printf '\\036'; [ -r \"$1\" ] && cat \"$1\"; printf '\\036'; hyprctl -j devices", "sh", root.rules] // i18n: not text
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.split("\x1e");
                root.names = Words.names(parts[2] ?? "");
                root.layouts = Words.parse(Words.option(parts[0]), Words.option(parts[1]), root.names);
                root.activeName = Words.activeKeymap(parts[3] ?? "");
                root.loaded = true;
                const then = reader.then;
                reader.then = null;
                if (then)
                    then();
            }
        }
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "configreloaded")
                root.restore();
        }
    }
}
