// The words Isla Files uses for Google Drive backups: badges, tips, strip lines and times.
.pragma library

// An account's label when Isla has none: the remote without a leading
// "gdrive-" or "drive-", first letter upper case.
function defaultLabel(remote) {
    const name = String(remote || "").replace(/^g?drive-/, "");
    return name ? name.charAt(0).toUpperCase() + name.slice(1) : "Google Drive";
}

// The remote of a Drive path ("drive:<remote>/<path>"), or "".
function remoteOf(drivePath) {
    if (!String(drivePath || "").startsWith("drive:"))
        return "";
    return drivePath.slice(6).split("/")[0];
}

function drivePath(remote, dest) {
    return "drive:" + remote + (dest ? "/" + dest : "");
}

function time(seconds) {
    return Qt.formatTime(new Date(seconds * 1000), "hh:mm");
}

// A Drive error ("drive:signedOut", rclone's message) in words.
function error(text, label) {
    return ({
            "drive:signedOut": label + " is signed out",
            "drive:offline": "no internet connection",
            "drive:uploadLimit": "Google's daily upload limit is reached"
        })[text] || String(text);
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

// "1,284".
function number(n) {
    return Number(n || 0).toLocaleString(Qt.locale("en_US"), "f", 0);
}

function count(n, one, many) {
    return number(n) + " " + (n === 1 ? one : many);
}

// Text made safe inside StyledText.
function escape(text) {
    return String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}

// "Copy, every day at 03:00", "Mirror, only when you ask" or "Packed, ...".
function plan(backup) {
    const mode = ({
            "mirror": "Mirror",
            "packed": "Packed"
        })[backup.mode] || "Copy";
    return mode + (backup.daily ? ", every day at " + backup.daily : ", only when you ask");
}

// What the last run did: "214 uploaded, 37 kept in Older versions", or
// for a packed backup "214 new or changed".
function result(backup) {
    const r = (backup.status && backup.status.result) || {};
    const parts = [(r.copied || 0) + (backup.mode === "packed" ? " new or changed" : " uploaded")];
    if (r.deleted)
        parts.push(r.deleted + " kept in Older versions");
    return parts.join(", ");
}

// What a status is about: its state, or why it failed or waits ("waiting"
// alone for a run that is due, after a Reconnect).
function why(s) {
    return s.state === "failed" || s.state === "waiting" ? s.reason || s.state : s.state;
}

// What stopped with an error when the core gave no message.
function failure(backup) {
    return (backup.mode === "packed" ? "restic" : "rclone") + " stopped with an error.";
}

// The badge's tip for a backup whose folder is `name`: a bold first line,
// then the body.
function tip(backup, name, label, sizeText) {
    const s = backup.status || {};
    switch (why(s)) {
    case "running":
        return name + ": backing up to " + label + "\n" + count(s.stats ? s.stats.files : 0, "file", "files") + " of " + count(s.stats ? s.stats.totalFiles : 0, "file", "files") + " so far.";
    case "waiting":
        return name + ": waiting to run\nThe backup to " + label + " starts in a moment, by itself.";
    case "offline":
        return name + ": waiting for the internet\nThe backup to " + label + " continues by itself when you are back online.";
    case "locked":
        return name + ": waiting for another backup to finish\nThe backup to " + label + " starts by itself once the other one is done.";
    case "uploadLimit":
        return name + ": daily upload limit reached\nGoogle accepts up to 750 GB of uploads a day per account. " + sizeText(s.stats ? s.stats.bytes : 0) + " of " + sizeText(s.stats ? s.stats.totalBytes : 0) + " went up; the rest continues " + when(s.retryAt) + ", by itself.";
    case "signedOut":
        return name + ": " + label + " is signed out\nOpen the folder and Reconnect. Your files in Drive are safe.";
    case "tooManyDeletes":
        return name + ": would remove " + count(s.wouldDelete, "file", "files") + "\nOpen the folder to review them before it runs.";
    case "error":
        return name + ": backup failed\n" + (s.message || failure(backup));
    default:
        return name + ": backed up to " + label + "\n" + plan(backup) + ". Last backup " + ago(s.lastSuccess) + ".";
    }
}

// The strip of a backup that waits to start by itself, or null.
function waitStrip(reason, label) {
    return ({
            "waiting": { tone: "wait", glyph: "timerSand", title: "Waiting to back up to " + label, sub: "It starts in a moment, by itself." },
            "offline": { tone: "wait", glyph: "wifiOff", title: "Waiting for the internet to back up to " + label, sub: "It continues by itself when you are back online." },
            "locked": { tone: "wait", glyph: "timerSand", title: "Waiting for another backup to finish", sub: "The backup to " + label + " starts by itself once the other one is done." }
        })[reason] || null;
}

// The folder strip's look and words for a backup, or null for none:
// {tone: "run" | "ok" | "bad" | "wait", glyph name, title, sub}.
function strip(backup, label, sizeText) {
    const s = backup.status || {};
    const to = label + ", " + (backup.mode === "packed" ? "packed" : backup.dest);
    const since = s.lastSuccess ? "Not backed up since " + day(s.lastSuccess) : "Not backed up yet";
    switch (why(s)) {
    case "running":
        return { tone: "run", glyph: "cloudUp", title: "Backing up to " + to, sub: plan(backup) + ". Started at " + time(s.started) + (s.manual ? " because you asked." : " on schedule.") };
    case "done":
        // A packed backup's `message` says why its old versions stayed.
        return { tone: "ok", glyph: "cloudCheck", title: "Backed up to " + to, sub: plan(backup) + ". Just now: " + result(backup) + "." + (s.message ? " " + s.message : "") };
    case "uploadLimit":
        return { tone: "wait", glyph: "timerSand", title: "Daily upload limit reached on " + label, sub: sizeText(s.stats ? s.stats.bytes : 0) + " went up today. The rest continues " + when(s.retryAt) + ", by itself." };
    case "signedOut":
        return { tone: "bad", glyph: "key", title: since + ": " + label + " is signed out", sub: "Google ended Isla's access, after a password change or when access is removed. Your files in Drive are safe." };
    case "tooManyDeletes":
        return { tone: "bad", glyph: "alertCircle", title: since + ": it would remove " + count(s.wouldDelete, "file", "files") + " from " + label, sub: "Scheduled backups stop when more than 50 files would go. Review them, then it runs." };
    case "error":
        return { tone: "bad", glyph: "alertCircle", title: since + ": the backup to " + label + " failed", sub: s.message || failure(backup) };
    default:
        return waitStrip(why(s), label);
    }
}

// The strip on a Drive folder that a backup fills.
function source(backup, tildePath) {
    const s = backup.status || {};
    const how = backup.mode === "mirror" ? "Mirror, made to match it " : "Copy, new and changed files added ";
    const sched = backup.daily ? "every night at " + backup.daily : "when you ask";
    return { tone: "ok", glyph: "folderSync", title: "Backup of " + tildePath + " on this computer", sub: how + sched + "." + (s.lastSuccess ? " Last run " + ago(s.lastSuccess) + "." : "") };
}
