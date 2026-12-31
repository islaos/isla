// The lines Focus's Unlock wait shows, one every few seconds: what the 15 minutes cost and what they could go to instead.
.pragma library

const LINES = [
    QT_TRID_NOOP("focus.messages.15MinutesIsOneMore"),
    QT_TRID_NOOP("focus.messages.thisScrollWillNotBe"),
    QT_TRID_NOOP("focus.messages.15MinutesOfEnglishIs"),
    QT_TRID_NOOP("focus.messages.tenPagesOfTheBook"),
    QT_TRID_NOOP("focus.messages.theCourseDoesNotFinish"),
    QT_TRID_NOOP("focus.messages.nothingNewHappenedThereIn"),
    QT_TRID_NOOP("focus.messages.boredIsFineBoredIs"),
    QT_TRID_NOOP("focus.messages.shortBreaksRestYouFeeds"),
    QT_TRID_NOOP("focus.messages.oneApplicationTodayBeatsTen"),
    QT_TRID_NOOP("focus.messages.theNextCallGoesBetter"),
    QT_TRID_NOOP("focus.messages.youSetThisBlockOn"),
    QT_TRID_NOOP("focus.messages.stillWantItInA"),
];

function count() {
    return LINES.length;
}

function at(i) {
    return qsTrId(LINES[((i % LINES.length) + LINES.length) % LINES.length]);
}
