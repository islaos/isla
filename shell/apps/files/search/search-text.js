// Pure text helpers for Find: HTML escaping, match highlighting, path expansion and place labels.
.pragma library

function escapeHtml(text) {
    return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}

// The name with the matched character ranges lit in the accent color.
function marked(name, ranges, accent) {
    const chars = Array.from(name);
    const spans = (ranges || []).slice().sort((a, b) => a[0] - b[0]);
    let out = "";
    let at = 0;
    for (const span of spans) {
        const start = Math.max(at, span[0]);
        const end = Math.min(chars.length, span[1]);
        if (end <= start) continue;
        out += escapeHtml(chars.slice(at, start).join(""));
        out += "<font color='" + accent + "'>" + escapeHtml(chars.slice(start, end).join("")) + "</font>"; // i18n: not text
        at = end;
    }
    return out + escapeHtml(chars.slice(at).join(""));
}

// The matched line of a content hit with the query lit.
function markedLine(line, query, accent) {
    const at = line.toLowerCase().indexOf(query.trim().toLowerCase());
    if (at < 0) return escapeHtml(line);
    const end = at + query.trim().length;
    const from = Math.max(0, at - 24);
    return (
        (from > 0 ? "\u2026" : "") +
        escapeHtml(line.slice(from, at)) +
        "<font color='" + // i18n: not text
        accent +
        "'>" +
        escapeHtml(line.slice(at, end)) +
        "</font>" +
        escapeHtml(line.slice(end))
    );
}

// A typed path with ~ expanded against home and no trailing slash.
function expand(text, home) {
    let path = text.trim();
    if (path === "~" || path.startsWith("~/")) path = home + path.slice(1);
    if (path.length > 1 && path.endsWith("/")) path = path.slice(0, -1);
    return path;
}

// Parent folder relative to home, "Documents / Lease", from its ~ form.
function place(parent) {
    if (parent === "~") return qsTrId("files.searchText.home");
    // Outside home the absolute path reads better as is.
    if (!parent.startsWith("~/")) return parent;
    return parent.slice(2).split("/").join(" / ");
}
