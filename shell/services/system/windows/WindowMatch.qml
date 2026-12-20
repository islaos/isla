// Matching an app's window by loose names: the lowercased names a label may go by, a window's class, and the best window for them.

import QtQuick
import Quickshell
import Quickshell.Hyprland

// The first link of Windows' chain (Windows): matching mirrors
// hypr-focus-or-launch, a window's class (its Wayland app id) compared
// case-insensitively with the names, the desktop entries they resolve to,
// and those entries' StartupWMClass.
Singleton {
    // Lowercased names an app may go by, from loose labels such as a tray
    // item's id ("Slack_status_icon_1", "indicator-solaar", "spotify-client").
    function namesFor(labels) {
        const names = new Set();
        const add = s => {
            if (s && s.length > 1)
                names.add(s);
        };
        for (const label of labels) {
            if (!label)
                continue;
            const raw = String(label).toLowerCase().trim();
            const bare = raw.replace(/_status_icon_\d+$/, "")
                .replace(/^(indicator|appindicator)[-_]/, "")
                .replace(/[-_](client|indicator|tray|tray-icon|desktop)$/, "");
            add(raw);
            add(bare);
            add(bare.split(/[\s\-_.]+/)[0]);
            const entry = DesktopEntries.heuristicLookup(bare);
            if (entry) {
                add(entry.id.toLowerCase());
                add(entry.startupClass.toLowerCase());
            }
        }
        return names;
    }

    function classOf(toplevel) {
        if (toplevel.wayland && toplevel.wayland.appId)
            return toplevel.wayland.appId.toLowerCase();
        const ipc = toplevel.lastIpcObject;
        return ipc && ipc.class ? String(ipc.class).toLowerCase() : "";
    }

    // The best window for a set of names, or null. An exact class wins over
    // a reverse-DNS tail ("org.telegram.desktop"), which wins over a word of
    // the class ("google-chrome"); shorter classes break ties, so "chrome"
    // finds the browser before a Chrome web app.
    function findWindow(names) {
        let best = null;
        let bestScore = 0;
        let bestLength = 0;
        for (const t of Hyprland.toplevels.values) {
            const cls = classOf(t);
            if (cls === "")
                continue;
            const words = cls.split(/[\-_.]+/);
            let score = 0;
            if (names.has(cls))
                score = 3;
            else if (cls.includes(".") && names.has(cls.substring(cls.lastIndexOf(".") + 1)))
                score = 2;
            else if (words.some(w => names.has(w)))
                score = 1;
            if (score > bestScore || (score > 0 && score === bestScore && cls.length < bestLength)) {
                best = t;
                bestScore = score;
                bestLength = cls.length;
            }
        }
        return best;
    }
}
