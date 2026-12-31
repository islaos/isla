// The words Isla Files uses for Google Drive backups: badges, tips, strip lines and times.
.pragma library
.import "drive-time.js" as Time
.import "../../../services/i18n/fill.js" as Fill

const NEW_OR_CHANGED = QT_TRID_NOOP("files.driveWords.nNewOrChanged");
const UPLOADED = QT_TRID_NOOP("files.driveWords.nUploaded");
const ASKED = QT_TRID_NOOP("files.driveWords.startedAtBecauseYouAsked");
const ON_SCHEDULE = QT_TRID_NOOP("files.driveWords.startedAtOnSchedule");

// An account's label when Isla has none: the remote without a leading
// "gdrive-" or "drive-", first letter upper case.
function defaultLabel(remote) {
    const name = String(remote || "").replace(/^g?drive-/, "");
    return name ? name.charAt(0).toUpperCase() + name.slice(1) : "Google Drive"; // i18n: not text
}

// The remote of a Drive path ("drive:<remote>/<path>"), or "".
function remoteOf(drivePath) {
    if (!String(drivePath || "").startsWith("drive:")) return "";
    return drivePath.slice(6).split("/")[0];
}

function drivePath(remote, dest) {
    return "drive:" + remote + (dest ? "/" + dest : "");
}

// A Drive error ("drive:signedOut", rclone's message) in words.
function error(text, label) {
    return (
        {
            "drive:signedOut": qsTrId("files.driveWords.isSignedOut").arg(label),
            "drive:offline": qsTrId("files.driveWords.noInternetConnection"),
            "drive:uploadLimit": qsTrId("files.driveWords.googlesDailyUploadLimitIs"),
        }[text] || String(text)
    );
}

// "1,284".
function number(n) {
    return Number(n || 0).toLocaleString(Qt.locale(qsTrId("files.driveWords.enUs")), "f", 0);
}

// A sentence with names in it, for views with no room for fill.js's import.
function say(sentence, values) {
    return Fill.fill(sentence, values);
}

function files(n) {
    return Fill.fill(qsTrId("files.driveWords.fileS", Number(n || 0)), [number(n)]);
}

// Text made safe inside StyledText.
function escape(text) {
    return String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}

// "Copy, every day at 03:00", "Mirror, only when you ask" or "Packed, ...".
function plan(backup) {
    //: Names of the backup modes.
    const names = { mirror: qsTrId("files.driveWords.mirror"), packed: qsTrId("files.driveWords.packed") };
    const mode = names[backup.mode] || qsTrId("files.driveWords.copy");
    return backup.daily
        ? Fill.fill(qsTrId("files.driveWords.everyDayAt"), [mode, backup.daily])
        : qsTrId("files.driveWords.onlyWhenYouAsk").arg(mode);
}

// What the last run did: "214 uploaded, 37 kept in Older versions", or
// for a packed backup "214 new or changed".
function result(backup) {
    const r = (backup.status && backup.status.result) || {};
    const parts = [qsTrId(backup.mode === "packed" ? NEW_OR_CHANGED : UPLOADED, r.copied || 0)];
    if (r.deleted) parts.push(qsTrId("files.driveWords.nKeptInOlderVersions", r.deleted));
    return parts.join(", ");
}

// What a status is about: its state, or why it failed or waits ("waiting"
// alone for a run that is due, after a Reconnect).
function why(s) {
    return s.state === "failed" || s.state === "waiting" ? s.reason || s.state : s.state;
}

// What stopped with an error when the core gave no message.
function failure(backup) {
    return qsTrId("files.driveWords.stoppedWithAnError").arg(backup.mode === "packed" ? "restic" : "rclone"); // i18n: not text
}

// A strip's look and words.
function look(tone, glyph, title, sub) {
    return { tone: tone, glyph: glyph, title: title, sub: sub };
}

// The strip of a backup that waits to start by itself, or null.
function waitStrip(reason, label) {
    if (reason === "waiting") {
        const title = qsTrId("files.driveWords.waitingToBackUpTo").arg(label);
        return look("wait", "timerSand", title, qsTrId("files.driveWords.itStartsInAMoment")); // i18n: not text
    }
    if (reason === "offline") {
        const title = qsTrId("files.driveWords.waitingForTheInternetTo").arg(label);
        return look("wait", "wifiOff", title, qsTrId("files.driveWords.itContinuesByItselfWhen")); // i18n: not text
    }
    if (reason !== "locked") return null;
    const sub = qsTrId("files.driveWords.theBackupToStartsBy").arg(label);
    return look("wait", "timerSand", qsTrId("files.driveWords.waitingForAnotherBackupTo"), sub); // i18n: not text
}

function running(s, backup, to) {
    const sub = Fill.fill(qsTrId(s.manual ? ASKED : ON_SCHEDULE), [plan(backup), Time.time(s.started)]);
    return look("run", "cloudUp", qsTrId("files.driveWords.backingUpTo").arg(to), sub); // i18n: not text
}

// A packed backup's `message` says why its old versions stayed.
function done(s, backup, to) {
    const sub = Fill.fill(qsTrId("files.driveWords.justNow"), [plan(backup), result(backup)]);
    const note = s.message ? " " + s.message : "";
    return look("ok", "cloudCheck", qsTrId("files.driveWords.backedUpTo").arg(to), sub + note); // i18n: not text
}

function uploadLimit(s, label, sizeText) {
    const sub = Fill.fill(qsTrId("files.driveWords.wentUpTodayTheRest"), [
        sizeText(s.stats ? s.stats.bytes : 0),
        Time.when(s.retryAt),
    ]);
    return look("wait", "timerSand", qsTrId("files.driveWords.dailyUploadLimitReachedOn").arg(label), sub); // i18n: not text
}

// The strips of a backup that stopped and waits for you, or null.
function stopped(s, backup, label) {
    const since = s.lastSuccess
        ? qsTrId("files.driveWords.notBackedUpSince").arg(Time.day(s.lastSuccess))
        : qsTrId("files.driveWords.notBackedUpYet");
    if (why(s) === "signedOut") {
        const sub = qsTrId("files.driveWords.googleEndedIslasAccessAfter");
        return look("bad", "key", Fill.fill(qsTrId("files.driveWords.isSignedOut2"), [since, label]), sub); // i18n: not text
    }
    if (why(s) === "tooManyDeletes") {
        const title = Fill.fill(qsTrId("files.driveWords.itWouldRemoveFrom"), [since, files(s.wouldDelete), label]);
        const sub = qsTrId("files.driveWords.scheduledBackupsStopWhenMore");
        return look("bad", "alertCircle", title, sub); // i18n: not text
    }
    if (why(s) !== "error") return null;
    const title = Fill.fill(qsTrId("files.driveWords.theBackupToFailed"), [since, label]);
    return look("bad", "alertCircle", title, s.message || failure(backup)); // i18n: not text
}

// The folder strip's look and words for a backup, or null for none:
// {tone: "run" | "ok" | "bad" | "wait", glyph name, title, sub}.
function strip(backup, label, sizeText) {
    const s = backup.status || {};
    const to = label + ", " + (backup.mode === "packed" ? qsTrId("files.driveWords.packed2") : backup.dest);
    if (why(s) === "running") return running(s, backup, to);
    if (why(s) === "done") return done(s, backup, to);
    if (why(s) === "uploadLimit") return uploadLimit(s, label, sizeText);
    return stopped(s, backup, label) || waitStrip(why(s), label);
}

// The strip on a Drive folder that a backup fills.
function source(backup, tildePath) {
    const s = backup.status || {};
    const mirror = backup.mode === "mirror";
    const nightly = mirror
        ? qsTrId("files.driveWords.mirrorMadeToMatchIt")
        : qsTrId("files.driveWords.copyNewAndChangedFiles");
    const asked = mirror
        ? qsTrId("files.driveWords.mirrorMadeToMatchItWhen")
        : qsTrId("files.driveWords.copyNewAndChangedFilesAdded");
    const how = backup.daily ? Fill.fill(nightly, [backup.daily]) : asked;
    return {
        tone: "ok",
        glyph: "folderSync",
        title: qsTrId("files.driveWords.backupOfOnThisComputer").arg(tildePath),
        sub: how + (s.lastSuccess ? " " + qsTrId("files.driveWords.lastRun").arg(Time.ago(s.lastSuccess)) : ""),
    };
}
