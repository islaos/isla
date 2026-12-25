// Windows with unsaved work, read from the title marks editors set: a leading "*" (GTK editors such as gedit) or "● " (VS Code and its forks).
.pragma library

// Only these marks are trusted: an app that marks nothing, or marks it
// elsewhere (Zed, the browsers, Isla's own web apps, KDE's trailing
// "file *", so Kate is missed), is not listed rather than guessed at. The
// file is the title's first " - " part, without a trailing "(folder)"
// (gedit's "*notes.txt (~/docs) - gedit"). A file part that ends in "*"
// too is a buffer name, not a mark (Emacs' "*scratch* - GNU Emacs").
function mark(title) {
    const t = String(title || "");
    if (t.startsWith("● ")) return t.slice(2);
    if (t.startsWith("*") && t.length > 1) return t.slice(1);
    return null;
}

function file(rest) {
    return rest
        .split(" - ")[0]
        .replace(/\s*\([^)]*\)\s*$/, "")
        .trim();
}

// [{title, cls}] to [{cls, file}], one per marked window.
function scan(windows) {
    const found = [];
    for (const w of windows) {
        const rest = mark(w.title);
        const name = rest === null ? "" : file(rest);
        if (name !== "" && !name.endsWith("*"))
            found.push({
                cls: w.cls,
                file: name,
            });
    }
    return found;
}

// Plain text for Qt's styled text: the marks it would read as tags.
function escape(text) {
    return String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}
