pragma Singleton

// The island palette as the --isla-* CSS custom properties the web apps' styles read.

import QtQuick
import Quickshell
import qs.services.state

// The island palette as the --isla-* custom properties the injected CSS
// reads, with the island font as --isla-font. The pages are the pill's
// black, so everything is derived the way the island draws on black: the
// accent made legible, raised surfaces as ink fills, WhatsApp's outgoing
// bubble as accent tinted into black. Pushed again live on every theme
// change (WebApp.restyle).
Singleton {
    id: root

    readonly property var palette: ({
            "black": "#000000",
            "primary": hex(Theme.accent),
            "on-primary": hex(Theme.inkOnAccent),
            "secondary": over(Theme.accent, 0.34),
            "surface-container": over(Theme.ink, 0.09),
            "surface-container-high": over(Theme.ink, 0.15),
            "on-surface": hex(Theme.ink),
            "on-surface-variant": over(Theme.ink, 0.6),
            "outline": over(Theme.ink, 0.34),
            "danger": hex(Theme.danger)
        })
    readonly property string css: {
        const decls = [];
        for (const [name, value] of Object.entries(palette)) {
            const c = Qt.color(value);
            const rgb = [c.r, c.g, c.b].map(v => Math.round(v * 255)).join(", ");
            decls.push(`--isla-${name}: ${value} !important;`, `--isla-${name}-rgb: ${rgb} !important;`);
        }
        decls.push(`--isla-font: ${JSON.stringify(Theme.font)} !important;`);
        return `html:root { ${decls.join(" ")} }`;
    }

    function hex(c) {
        const to = v => Math.round(v * 255).toString(16).padStart(2, "0");
        return "#" + to(c.r) + to(c.g) + to(c.b);
    }

    // `c` at `alpha` over black, as an opaque color.
    function over(c, alpha) {
        return hex(Qt.rgba(c.r * alpha, c.g * alpha, c.b * alpha, 1));
    }
}
