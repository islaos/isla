pragma Singleton

// Desktop entries, fuzzy search over them, and which already have a window.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services.state
import "../guide/features.js" as Registry

// Desktop entries, fuzzy search over them, and which ones already have a
// window. "Has a window" mirrors hypr-focus-or-launch: a toplevel whose app
// id is the entry's desktop id or its StartupWMClass, case-insensitively.
Singleton {
    id: root

    // Isla's own entries (isla-*: Spotify and the web apps for the rest
    // of the desktop) are left out: the launcher lists those apps from
    // IslaState.apps.
    readonly property var entries: DesktopEntries.applications.values
        .filter(e => !e.noDisplay && !e.id.startsWith("isla-"))
        .sort((a, b) => a.name.localeCompare(b.name))
    // The entries an island app stands for (IslaApp's desktopEntry): a
    // search finds the app instead, an open window still lists the entry.
    readonly property var claimed: IslaState.apps.map(a => a.desktopEntry).filter(id => id !== "")

    readonly property var openAppIds: {
        const ids = {};
        for (const t of ToplevelManager.toplevels.values)
            if (t.appId)
                ids[t.appId.toLowerCase()] = true;
        return ids;
    }

    function isOpen(entry) {
        const ids = openAppIds;
        return ids[entry.id.toLowerCase()] === true
            || (entry.startupClass !== "" && ids[entry.startupClass.toLowerCase()] === true);
    }

    function folded(text) {
        const flat = typeof text === "string" ? text : Array.from(text).join(" ");
        return Registry.fold(flat);
    }

    // Subsequence: every query letter in order. Consecutive letters and
    // letters that start a word score higher, gaps cost.
    function subsequence(t, q) {
        let score = 0;
        let ti = 0;
        let prev = -2;
        for (const ch of q) {
            const found = t.indexOf(ch, ti);
            if (found < 0)
                return 0;
            score += found === prev + 1 ? 12 : 4;
            if (found === 0 || /[\s\-_.]/.test(t[found - 1]))
                score += 10;
            score -= Math.min(found - ti, 10);
            prev = found;
            ti = found + 1;
        }
        return Math.max(1, 300 + score);
    }

    // Ranks one string (or list of strings) against the query; 0 is no match.
    function rank(text, q) {
        if (!text || text.length === 0)
            return 0;
        const t = folded(text);
        if (t === q)
            return 1000;
        if (t.startsWith(q))
            return 900 - Math.min(t.length, 80);
        const words = t.split(/[\s\-_.]+/);
        if (words.some(w => w.startsWith(q)))
            return 800 - Math.min(t.length, 80);
        const at = t.indexOf(q);
        if (at >= 0)
            return 700 - Math.min(at, 80);
        return subsequence(t, q);
    }

    // Before anything is typed only apps with a window are listed, so the
    // launcher doubles as a switcher; typing searches every entry and the
    // island's own apps (IslaState.apps). A result carries either `entry`
    // (a desktop entry) or `app` (an island app), plus the `name` and
    // `detail` its row shows.
    function search(query) {
        const q = Registry.fold(query.trim());
        const scored = [];
        for (const entry of entries) {
            const open = isOpen(entry);
            if (q === "" ? !open : claimed.includes(entry.id))
                continue;
            let score = 1;
            if (q !== "") {
                // The binary name finds apps by command (e.g. "code"), but
                // only as a prefix: every Chrome web app runs google-chrome.
                const exec = entry.command.length > 0 ? entry.command[0] : "";
                const bin = exec.substring(exec.lastIndexOf("/") + 1).toLowerCase();
                score = Math.max(
                    rank(entry.name, q),
                    0.6 * rank(entry.genericName, q),
                    0.55 * rank(entry.keywords, q),
                    bin.startsWith(q) ? 0.5 * rank(bin, q) : 0);
                if (score <= 0)
                    continue;
            }
            // Open apps win ties.
            scored.push({ entry: entry, app: null, name: entry.name, detail: entry.genericName || entry.comment, open: open, score: score + (open ? 40 : 0) });
        }
        if (q !== "") {
            for (const app of IslaState.apps) {
                const score = Math.max(rank(app.title, q), rank(app.name, q), 0.55 * rank(app.keywords, q));
                // Ahead of a desktop entry of the same name, even an open
                // one: the island's app is what its keybind opens too.
                if (score > 0)
                    scored.push({ entry: null, app: app, name: app.title, detail: [app.description, app.shortcut].filter(s => s).join(", "), open: false, score: score + 50 });
            }
        }
        scored.sort((a, b) => b.score - a.score || a.name.localeCompare(b.name));
        return scored;
    }
}
