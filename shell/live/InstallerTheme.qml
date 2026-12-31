// Writes Isla's current tokens for the installer: install-islaos reads them as the user, before pkexec, so Calamares opens in the same mode and colors.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.state

// Calamares runs as root and cannot read the user's session, so the shell
// leaves a snapshot in the user's runtime directory, rewritten as the
// theme changes (a light or dark switch, a palette or theme change). The
// values are the theme's targets (never the crossfade's in-between
// colors) as opaque "#rrggbb", a translucent one laid over the sheet.
// modules/islaos/calamares/theme/render.py is the reader.
Scope {
    id: snapshot

    readonly property var t: Theme.tokens
    readonly property string path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/isla-installer-theme.json" // i18n: not text

    function hex(v) {
        return Math.max(0, Math.min(255, Math.round(v * 255))).toString(16).padStart(2, "0");
    }

    // Token `name` over the sheet, "#rrggbb"; "" when the theme has none.
    function opaque(name) {
        if (!t[name] || !t.sheet)
            return "";
        const c = Qt.color(t[name]);
        const g = Qt.color(t.sheet);
        const mixed = ch => c[ch] * c.a + g[ch] * (1 - c.a);
        return "#" + hex(mixed("r")) + hex(mixed("g")) + hex(mixed("b"));
    }

    readonly property string json: {
        const out = {
            mode: Theme.dark ? "dark" : "light"
        };
        // The installer's names, and the Isla token each one reads.
        const names = {
            sheet: "sheet",
            raised: "raised",
            chip: "raisedHigh",
            selected: "selected",
            accent: "accent",
            inkOnAccent: "inkOnAccent",
            ink: "ink",
            inkDim: "inkDim",
            inkFaint: "inkFaint",
            danger: "danger"
        };
        for (const k of Object.keys(names)) {
            const v = opaque(names[k]);
            if (v !== "")
                out[k] = v;
        }
        return JSON.stringify(out);
    }

    FileView {
        id: file

        path: snapshot.path
        atomicWrites: true
        printErrors: false
    }

    onJsonChanged: file.setText(json)
    Component.onCompleted: file.setText(json)
}
