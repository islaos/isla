// Mail's banner copy and icon: the sender as the title, the subject and snippet as the body, and the mail glyph tile as SVG.
.pragma library

// A sender's text with no markup left: every view of a banner shows it
// as plain text, but a Text left on AutoText would parse tags (an <img>
// in a sender's name must never reach Qt's StyledText), so angle
// brackets become look-alike quotes and control characters spaces.
function plain(text) {
    return String(text || "")
        .replace(/</g, "\u2039")
        .replace(/>/g, "\u203A")
        .replace(/[\u0000-\u001f\u007f]/g, " ");
}

// The sender's name, else the address.
function summary(message) {
    const from = message.from || {};
    return plain(from.name || from.email) || qsTrId("mail.notices.newMail");
}

// "Subject · snippet", as the calendar's banners join their parts.
function body(message) {
    const subject = plain(message.subject) || qsTrId("mail.notices.noSubject");
    const snippet = plain(message.snippet);
    return snippet ? subject + " · " + snippet : subject;
}

// The banner's 40 px picture: the mail glyph in `color` on the island's
// quiet fill, as the calendar's banners draw theirs.
function iconSvg(codePoint, color, fill, font) {
    const cp = codePoint.toString(16).toUpperCase();
    return (
        "<svg xmlns='http://www.w3.org/2000/svg' width='40' height='40' viewBox='0 0 40 40'>" + // i18n: not text
        "<rect width='40' height='40' rx='10' fill='" + // i18n: not text
        fill +
        "'/>" +
        "<text x='20' y='27' text-anchor='middle' font-family='" + // i18n: not text
        font +
        "' font-size='19' fill='" + // i18n: not text
        color +
        "'>&#x" +
        cp +
        ";</text></svg>"
    );
}
