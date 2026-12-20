// Clock words for Drive backups: times, days and how long ago.
.pragma library

function time(seconds) {
    return Qt.formatTime(new Date(seconds * 1000), "hh:mm");
}

// "today at 14:10", "tomorrow at 14:10", "on Nov 5 at 14:10".
function when(seconds) {
    const date = new Date(seconds * 1000);
    const now = new Date();
    const start = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
    const t = date.getTime();
    const at = " at " + time(seconds);
    if (t >= start && t < start + 86400000)
        return "today" + at;
    if (t >= start + 86400000 && t < start + 2 * 86400000)
        return "tomorrow" + at;
    return "on " + Qt.formatDate(date, "MMM d") + at;
}

// "Oct 30", or "today", "yesterday".
function day(seconds) {
    const date = new Date(seconds * 1000);
    const now = new Date();
    const start = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
    if (date.getTime() >= start)
        return "today";
    if (date.getTime() >= start - 86400000)
        return "yesterday";
    return Qt.formatDate(date, date.getFullYear() === now.getFullYear() ? "MMM d" : "MMM d yyyy");
}

// "just now", "at 14:05", "yesterday", "Oct 30".
function ago(seconds) {
    const passed = Date.now() / 1000 - seconds;
    if (passed < 120)
        return "just now";
    const d = day(seconds);
    return d === "today" ? "at " + time(seconds) : d;
}
