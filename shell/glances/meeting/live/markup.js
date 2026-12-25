// Rich text bits for the meeting rows and cards (Text.StyledText): escaped text and coloured, optionally bold spans.
.pragma library

function esc(s) {
    return String(s ?? "")
        .replace(/&/g, "&amp;")
        .replace(/</g, "&lt;")
        .replace(/>/g, "&gt;");
}

// `s` escaped in `color` (a QML color or "#rrggbb"), bold when asked.
function tint(s, color, bold) {
    const t = '<font color="' + color + '">' + esc(s) + "</font>"; // i18n: not text
    return bold ? "<b>" + t + "</b>" : t;
}
