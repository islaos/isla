// The tips on a Drive backup's badge: progress, the upload limit and what went wrong.

// "12 files of 40 files so far."
function progress(s) {
    const stats = s.stats || {};
    return [
        Words.count(stats.files || 0, "file", "files"),
        " of ",
        Words.count(stats.totalFiles || 0, "file", "files"),
        " so far.",
    ].join("");
}

// The body of the daily upload limit tip.
function limit(s, sizeText) {
    const stats = s.stats || {};
    const sent = sizeText(stats.bytes || 0) + " of " + sizeText(stats.totalBytes || 0) + " went up";
    return (
        "Google accepts up to 750 GB of uploads a day per account. " +
        sent +
        "; the rest continues " +
        Time.when(s.retryAt) +
        ", by itself."
    );
}

// The badge's tip for a backup whose folder is `name`: a bold first line,
// then the body.
function tip(backup, name, label, sizeText) {
    const s = backup.status || {};
    const to = `The backup to ${label}`;
    switch (Words.why(s)) {
        case "running":
            return `${name}: backing up to ${label}\n${progress(s)}`;
        case "waiting":
            return `${name}: waiting to run\n${to} starts in a moment, by itself.`;
        case "offline":
            return `${name}: waiting for the internet\n${to} continues by itself when you are back online.`;
        case "locked":
            return `${name}: waiting for another backup to finish\n${to} starts by itself once the other one is done.`;
        case "uploadLimit":
            return `${name}: daily upload limit reached\n${limit(s, sizeText)}`;
        case "signedOut":
            return `${name}: ${label} is signed out\nOpen the folder and Reconnect. Your files in Drive are safe.`;
        case "tooManyDeletes":
            return `${name}: would remove ${Words.count(s.wouldDelete, "file", "files")}\nOpen the folder to review them before it runs.`;
        case "error":
            return `${name}: backup failed\n${s.message || Words.failure(backup)}`;
        default:
            return `${name}: backed up to ${label}\n${Words.plan(backup)}. Last backup ${Time.ago(s.lastSuccess)}.`;
    }
}
