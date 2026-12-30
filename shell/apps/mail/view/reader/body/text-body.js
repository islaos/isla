// A plain text body as Qt rich text: escaped, links made clickable, quoted lines (">") faint, line breaks and spaces kept.
.pragma library

const URL = /https?:\/\/[^\s<>"']+[^\s<>"'.,;:!?)\]]/g;

function escape(s) {
    return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
}

// Links found in the raw line, so escaping never ends up inside one.
function linkify(line, accent) {
    let out = "";
    let at = 0;
    URL.lastIndex = 0;
    for (let m = URL.exec(line); m !== null; m = URL.exec(line)) {
        const url = escape(m[0]);
        out += escape(line.slice(at, m.index)) + '<a href="' + url + '" style="color:' + accent + '">' + url + "</a>"; // i18n: not text
        at = m.index + m[0].length;
    }
    return out + escape(line.slice(at));
}

// `faint` is the quoted lines' colour, `accent` the links'.
function html(text, faint, accent) {
    const lines = String(text || "")
        .replace(/\r\n?/g, "\n")
        .split("\n");
    const out = lines.map(
        (l) =>
            /^\s*>/.test(l) ? '<span style="color:' + faint + '">' + linkify(l, accent) + "</span>" : linkify(l, accent) // i18n: not text
    );
    return '<div style="white-space:pre-wrap">' + out.join("<br>") + "</div>"; // i18n: not text
}
