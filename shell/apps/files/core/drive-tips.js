// The tips on a Drive backup's badge: progress, the upload limit and what went wrong.
.import "../../../services/i18n/fill.js" as Fill

// "12 files of 40 files so far."
function progress(s) {
    const stats = s.stats || {};
    return Fill.fill(qsTr("%1 of %2 so far."), [Words.files(stats.files || 0), Words.files(stats.totalFiles || 0)]);
}

// The body of the daily upload limit tip.
function limit(s, sizeText) {
    const stats = s.stats || {};
    return Fill.fill(
        qsTr(
            "Google accepts up to 750 GB of uploads a day per account. %1 of %2 went up; the rest continues %3, by itself."
        ),
        [sizeText(stats.bytes || 0), sizeText(stats.totalBytes || 0), Time.when(s.retryAt)]
    );
}

// A backup that waits to start by itself.
function waiting(reason, say) {
    if (reason === "waiting") return say(qsTr("%1: waiting to run\nThe backup to %2 starts in a moment, by itself."));
    if (reason === "offline")
        return say(
            qsTr("%1: waiting for the internet\nThe backup to %2 continues by itself when you are back online.")
        );
    if (reason !== "locked") return "";
    return say(
        qsTr("%1: waiting for another backup to finish\nThe backup to %2 starts by itself once the other one is done.")
    );
}

// A backup that stopped, or "".
function stopped(backup, name, say, sizeText) {
    const s = backup.status || {};
    const reason = Words.why(s);
    if (reason === "uploadLimit") return qsTr("%1: daily upload limit reached").arg(name) + "\n" + limit(s, sizeText);
    if (reason === "signedOut")
        return say(qsTr("%1: %2 is signed out\nOpen the folder and Reconnect. Your files in Drive are safe."));
    if (reason === "error") return qsTr("%1: backup failed").arg(name) + "\n" + (s.message || Words.failure(backup));
    if (reason !== "tooManyDeletes") return "";
    const sentence = qsTr("%1: would remove %2\nOpen the folder to review them before it runs.");
    return Fill.fill(sentence, [name, Words.files(s.wouldDelete)]);
}

// The badge's tip for a backup whose folder is `name`: a bold first line,
// then the body.
function tip(backup, name, label, sizeText) {
    const s = backup.status || {};
    const say = (sentence) => Fill.fill(sentence, [name, label]);
    if (Words.why(s) === "running") return say(qsTr("%1: backing up to %2")) + "\n" + progress(s);
    const other = waiting(Words.why(s), say) || stopped(backup, name, say, sizeText);
    if (other) return other;
    const sentence = qsTr("%1: backed up to %2\n%3. Last backup %4.");
    return Fill.fill(sentence, [name, label, Words.plan(backup), Time.ago(s.lastSuccess)]);
}
