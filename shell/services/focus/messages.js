// The lines Focus's Unlock wait shows, one every few seconds: what the 15 minutes cost and what they could go to instead.
.pragma library

const LINES = [
    "15 minutes is one more job application.",
    "This scroll will not be remembered tonight. The work will.",
    "15 minutes of English is a whole lesson.",
    "Ten pages of the book are waiting.",
    "The course does not finish itself.",
    "Nothing new happened there in the last hour.",
    "Bored is fine. Bored is where ideas start.",
    "Short breaks rest you. Feeds do not.",
    "One application today beats ten someday.",
    "The next call goes better with a clear head.",
    "You set this block on a good day. Trust that day.",
    "Still want it in a minute? Then it is yours."
];

function count() {
    return LINES.length;
}

function at(i) {
    return LINES[((i % LINES.length) + LINES.length) % LINES.length];
}
