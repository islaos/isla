// The tips on a Drive backup's badge: progress, the upload limit and what went wrong.
.import "drive-time.js" as Time
.import "drive-words.js" as Words
.import "../../../services/i18n/fill.js" as Fill

// "12 files of 40 files so far."
function progress(s) {
    const stats = s.stats || {};
    return Fill.fill(qsTrId("files.driveTips.ofSoFar"), [
        Words.files(stats.files || 0),
        Words.files(stats.totalFiles || 0),
    ]);
}

// The body of the daily upload limit tip.
function limit(s, sizeText) {
    const stats = s.stats || {};
    return Fill.fill(qsTrId("files.driveTips.googleAcceptsUpTo750"), [
        sizeText(stats.bytes || 0),
        sizeText(stats.totalBytes || 0),
        Time.when(s.retryAt),
    ]);
}

// A backup that waits to start by itself.
function waiting(reason, say) {
    if (reason === "waiting") return say(qsTrId("files.driveTips.waitingToRunTheBackup"));
    if (reason === "offline") return say(qsTrId("files.driveTips.waitingForTheInternetThe"));
    if (reason !== "locked") return "";
    return say(qsTrId("files.driveTips.waitingForAnotherBackupTo"));
}

// A backup that stopped, or "".
function stopped(backup, name, say, sizeText) {
    const s = backup.status || {};
    const reason = Words.why(s);
    if (reason === "uploadLimit")
        return qsTrId("files.driveTips.dailyUploadLimitReached").arg(name) + "\n" + limit(s, sizeText);
    if (reason === "signedOut") return say(qsTrId("files.driveTips.isSignedOutOpenThe"));
    if (reason === "error")
        return qsTrId("files.driveTips.backupFailed").arg(name) + "\n" + (s.message || Words.failure(backup));
    if (reason !== "tooManyDeletes") return "";
    const sentence = qsTrId("files.driveTips.wouldRemoveOpenTheFolder");
    return Fill.fill(sentence, [name, Words.files(s.wouldDelete)]);
}

// The badge's tip for a backup whose folder is `name`: a bold first line,
// then the body.
function tip(backup, name, label, sizeText) {
    const s = backup.status || {};
    const say = (sentence) => Fill.fill(sentence, [name, label]);
    if (Words.why(s) === "running") return say(qsTrId("files.driveTips.backingUpTo")) + "\n" + progress(s);
    const other = waiting(Words.why(s), say) || stopped(backup, name, say, sizeText);
    if (other) return other;
    const sentence = qsTrId("files.driveTips.backedUpToLastBackup");
    return Fill.fill(sentence, [name, label, Words.plan(backup), Time.ago(s.lastSuccess)]);
}
