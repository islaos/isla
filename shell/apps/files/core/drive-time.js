// Clock words for Drive backups: times, days and how long ago.
.pragma library
.import "../../../services/i18n/fill.js" as Fill
.import "../../../services/i18n/locale.js" as Lang

function time(seconds) {
    return Qt.formatTime(new Date(seconds * 1000), "hh:mm");
}

// "today at 14:10", "tomorrow at 14:10", "on Nov 5 at 14:10".
function when(seconds) {
    const date = new Date(seconds * 1000);
    const now = new Date();
    const start = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
    const t = date.getTime();
    const at = time(seconds);
    if (t >= start && t < start + 86400000) return qsTrId("files.driveTime.todayAt").arg(at);
    if (t >= start + 86400000 && t < start + 2 * 86400000) return qsTrId("files.driveTime.tomorrowAt").arg(at);
    return Fill.fill(qsTrId("files.driveTime.onAt"), [
        Lang.chosen().toString(date, qsTrId("files.driveTime.mmmD")),
        at,
    ]);
}

function startOfToday() {
    const now = new Date();
    return new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
}

// "Oct 30", or "today", "yesterday".
function day(seconds) {
    const date = new Date(seconds * 1000);
    const now = new Date();
    const start = startOfToday();
    if (date.getTime() >= start) return qsTrId("files.driveTime.today");
    if (date.getTime() >= start - 86400000) return qsTrId("files.driveTime.yesterday");
    const format =
        date.getFullYear() === now.getFullYear() ? qsTrId("files.driveTime.mmmD") : qsTrId("files.driveTime.mmmDYyyy");
    return Lang.chosen().toString(date, format);
}

// "just now", "at 14:05", "yesterday", "Oct 30".
function ago(seconds) {
    const passed = Date.now() / 1000 - seconds;
    if (passed < 120) return qsTrId("files.driveTime.justNow");
    return seconds * 1000 >= startOfToday() ? qsTrId("files.driveTime.at").arg(time(seconds)) : day(seconds);
}
