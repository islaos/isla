// The lines Focus's Unlock wait shows, one every few seconds: what the 15 minutes cost and what they could go to instead.
.pragma library

const LINES = [
    QT_TR_NOOP("15 minutes is one more job application."),
    QT_TR_NOOP("This scroll will not be remembered tonight. The work will."),
    QT_TR_NOOP("15 minutes of English is a whole lesson."),
    QT_TR_NOOP("Ten pages of the book are waiting."),
    QT_TR_NOOP("The course does not finish itself."),
    QT_TR_NOOP("Nothing new happened there in the last hour."),
    QT_TR_NOOP("Bored is fine. Bored is where ideas start."),
    QT_TR_NOOP("Short breaks rest you. Feeds do not."),
    QT_TR_NOOP("One application today beats ten someday."),
    QT_TR_NOOP("The next call goes better with a clear head."),
    QT_TR_NOOP("You set this block on a good day. Trust that day."),
    QT_TR_NOOP("Still want it in a minute? Then it is yours."),
];

function count() {
    return LINES.length;
}

function at(i) {
    return qsTr(LINES[((i % LINES.length) + LINES.length) % LINES.length]);
}
