// The page an HTML message loads as: the helper's sanitized HTML behind a Content Security Policy (remote images only once shown) on a white sheet.
.pragma library

// No scripts, frames, fonts or fetches; inline styles; images from data:
// only, plus https: once the user asked for this conversation's images.
function policy(images) {
    return "default-src 'none'; style-src 'unsafe-inline'; img-src data:" + (images ? " https:" : ""); // i18n: not text
}

// The meta and the base style go first, so the parser puts them in the
// head whatever the message's own markup is (a second <html> or <head>
// only merges into these).
function wrap(html, images) {
    const head =
        '<!DOCTYPE html><meta http-equiv="Content-Security-Policy" content="' + // i18n: not text
        policy(images) +
        '">' +
        '<meta charset="utf-8"><meta name="color-scheme" content="light">' + // i18n: not text
        "<style>html{background:#fff}body{margin:0;padding:10px 14px;color:#1f1f1f;background:#fff;" + // i18n: not text
        'font:14px/1.5 "TeX Gyre Heros",Helvetica,Arial,sans-serif;overflow-wrap:break-word}' + // i18n: not text
        "img{max-width:100%;height:auto}a{color:#1a5fb4}pre{white-space:pre-wrap}" +
        "blockquote{margin:0 0 0 8px;padding-left:10px;border-left:2px solid #ccc;color:#555}</style>"; // i18n: not text
    return head + String(html || "");
}

// Links the reader hands to the system: web and mail addresses only.
function opensOutside(url) {
    return /^(https?|mailto):/i.test(String(url));
}
