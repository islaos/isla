pragma Singleton

// The active theme's tokens as the --isla-* CSS custom properties the web apps' styles read.

import QtQuick
import Quickshell
import qs.services.state

// Every Theme token as --isla-<kebab-name> (sheet, raised, ink-dim,
// accent-tint, ...) with an --isla-<name>-rgb twin ("r, g, b") for
// rgba(var(--x-rgb), alpha), the mode as --isla-scheme and
// `color-scheme`, and the island font as --isla-font. Read from the
// theme's target tokens, not the crossfading ones, so a switch restyles
// the pages once (WebApp.restyle). docs/themes.md lists the tokens.
Singleton {
    id: root

    readonly property string scheme: Theme.active.variant === "light" ? "light" : "dark"

    readonly property string css: {
        const decls = [];
        for (const [name, value] of Object.entries(Theme.tokens)) {
            const kebab = name.replace(/[A-Z]/g, m => "-" + m.toLowerCase());
            const c = Qt.color(value);
            decls.push(`--isla-${kebab}: ${cssColor(c)} !important;`, `--isla-${kebab}-rgb: ${triplet(c)} !important;`);
        }
        decls.push(`--isla-scheme: ${scheme} !important;`, `--isla-font: ${JSON.stringify(Theme.font)} !important;`);
        return `html:root { ${decls.join(" ")} color-scheme: ${scheme} !important; }`;
    }

    function triplet(c) {
        return [c.r, c.g, c.b].map(v => Math.round(v * 255)).join(", ");
    }

    function cssColor(c) {
        if (c.a >= 0.999)
            return "rgb(" + triplet(c) + ")";
        return `rgba(${triplet(c)}, ${Math.round(c.a * 1000) / 1000})`;
    }
}
