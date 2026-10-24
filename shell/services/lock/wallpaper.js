// Reads the wallpaper paths out of Noctalia's settings.toml: each monitor's ([wallpaper.monitors.DP-2] path) and the default ([wallpaper.default] path).
.pragma library

// {monitors: {"DP-2": "/path.png"}, fallback: "/path.png"}. Only the
// lines it needs: a table header, then `path = "..."` (basic string, the
// \" and \\ escapes) inside the tables above; anything else is skipped.
function parse(text) {
    const out = {
        monitors: {},
        fallback: ""
    };
    // The table the lines below belong to: a monitor's name, "" for the
    // default, null for any other table.
    let table = null;
    for (const raw of String(text || "").split("\n")) {
        const line = raw.trim();
        const head = line.match(/^\[\s*wallpaper\.(default|monitors\.(?:"([^"]+)"|([^\]\s]+)))\s*\]$/);
        if (head) {
            table = head[1] === "default" ? "" : (head[2] ?? head[3]);
            continue;
        }
        if (line.startsWith("[")) {
            table = null;
            continue;
        }
        const value = line.match(/^path\s*=\s*"((?:[^"\\]|\\.)*)"/);
        if (!value || table === null)
            continue;
        const path = value[1].replace(/\\(["\\])/g, "$1");
        if (table === "")
            out.fallback = path;
        else
            out.monitors[table] = path;
    }
    return out;
}
