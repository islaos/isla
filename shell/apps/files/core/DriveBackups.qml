// Google Drive for Isla Files: the accounts, the folder backups with their badges, sign in, and the backup and copy commands.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.core
import qs.services.state
import "drive-words.js" as Words
import "format.js" as Format

// `Files.drive` (PROTOCOL.md, "Google Drive"). Holds the backups as
// `driveBackups` answers them, asked again on `driveBackupsChanged`; the
// accounts are the `cloud` places. A manual run that ends done emits
// `finished`, a `driveCopy` started through `copy` emits `copied`.
Scope {
    id: drive

    required property CoreProcess core
    required property var places

    property var backups: []
    readonly property var accounts: places.filter(p => p.kind === "cloud")
    // The remote whose sign in is waiting on the browser, or "".
    property string connecting: ""
    // Whether Packed can be chosen: the core has the repository password.
    property bool packedAvailable: false
    // Packed backups' mounts and their paths (core/DrivePacked.qml).
    readonly property alias packed: drivePacked
    // This computer's name, for the default folder in Drive.
    property string hostname: ""
    // driveCopy jobs started here: id -> {dest, after}.
    property var copies: ({})

    signal connectEvent(var message)
    signal finished(var backup)
    signal copied(var job, string label)

    function refresh() {
        core.request("driveBackups", {}, (ok, result) => {
            if (ok) {
                drive.packedAvailable = result.packed === true;
                drive.take(result.backups || []);
            }
        });
    }

    // Emits `finished` for each run the user started that has just ended
    // done.
    function take(next) {
        for (const backup of next) {
            const was = backups.find(b => b.id === backup.id);
            const s = backup.status || {};
            if (was && s.state === "done" && s.manual && (was.status || {}).finished !== s.finished)
                finished(backup);
        }
        backups = next;
    }

    function labelOf(remote) {
        const place = accounts.find(p => p.device === remote);
        return place ? place.name : Words.defaultLabel(remote);
    }

    function backupFor(localPath) {
        return backups.find(b => b.source === localPath) || null;
    }

    // The copy or mirror backup filling the Drive folder `drivePath` (a
    // packed one fills no folder of its own).
    function backupForDest(drivePath) {
        return backups.find(b => b.mode !== "packed" && Words.drivePath(b.remote, b.dest) === drivePath) || null;
    }

    // `callback(ok, mountPathOrError)`, once `remote`'s packed backups
    // are mounted.
    function mountPacked(remote, callback) {
        drivePacked.mount(remote, callback);
    }

    function packedPathFor(backup) {
        return drivePacked.pathFor(backup);
    }

    function backupForTag(name) {
        return drivePacked.backupForTag(name);
    }

    // Drive folders and packed backups take no local edits (rename,
    // trash, delete, paste, new folder).
    function isReadOnly(path) {
        return String(path).startsWith("drive:") || drivePacked.isPacked(path);
    }

    // null, or {state, reason, glyph, color, tip, progress} for the folder
    // at `localPath`; `tip` is a bold first line and its body.
    function badgeFor(localPath) {
        const backup = backupFor(localPath);
        const s = backup ? backup.status || {} : null;
        if (!s || (s.state === "idle" && !s.lastSuccess))
            return null;
        const stats = s.stats || {};
        const look = {
            "running": ["cloudUp", Theme.accent],
            "waiting": [s.reason === "offline" ? "wifiOff" : "timerSand", Theme.warning],
            "failed": ["alertCircle", Theme.danger]
        }[s.state] || ["cloudCheck", Theme.success];
        return {
            "state": s.state,
            "reason": s.reason || "",
            "glyph": look[0],
            "color": look[1],
            "progress": stats.totalBytes > 0 ? stats.bytes / stats.totalBytes : 0,
            "tip": Words.tip(backup, Format.baseName(localPath), labelOf(backup.remote), Format.formatSize)
        };
    }

    // "" or what the account's backups say: "running", "signedOut",
    // "uploadLimit", "offline" (the worst first).
    function accountState(remote) {
        const states = backups.filter(b => b.remote === remote).map(b => b.status || {});
        for (const want of ["signedOut", "uploadLimit", "offline"])
            if (states.some(s => s.reason === want && (s.state === "failed" || s.state === "waiting")))
                return want;
        return states.some(s => s.state === "running") ? "running" : "";
    }

    function defaultDest(localPath) {
        return "Backup/" + (hostname || "desktop") + "/" + Format.baseName(localPath);
    }

    function connect(label, callback) {
        core.request("driveConnect", {
            "label": label
        }, (ok, result) => {
            if (ok)
                drive.connecting = result.remote;
            if (callback)
                callback(ok, ok ? result.remote : result);
        });
    }

    // `callback(ok, remoteOrError)`, like `connect`.
    function reconnect(remote, callback) {
        connecting = remote;
        core.request("driveReconnect", {
            "remote": remote
        }, (ok, result) => {
            if (!ok && drive.connecting === remote)
                drive.connecting = "";
            if (callback)
                callback(ok, ok ? remote : result);
        });
    }

    // `then()` runs once the core has stopped the sign in and sent its
    // `cancelled` event.
    function cancelConnect(remote, then) {
        if (connecting === remote)
            connecting = "";
        core.request("driveConnectCancel", {
            "remote": remote
        }, () => {
            if (then)
                then();
        });
    }

    // A `driveConnect` event. Once an account is back the core makes the
    // backups it held for being signed out due again; they run as
    // scheduled runs, with Mirror's dry run guard.
    function connectUpdate(message) {
        if (message.state === "waiting")
            connecting = message.remote;
        else if (connecting === message.remote)
            connecting = "";
        connectEvent(message);
    }

    // `callback(ok, savedBackupOrError)`.
    function save(backup, callback) {
        core.request("driveBackupSave", {
            "backup": backup
        }, (ok, result) => {
            if (ok)
                drive.refresh();
            if (callback)
                callback(ok, ok ? result.backup : result);
        });
    }

    function remove(id) {
        core.request("driveBackupRemove", {
            "backup": id
        }, ok => {
            if (ok)
                drive.refresh();
        });
    }

    // The dry run of a backup (an id or a draft): `callback(ok, plan)`.
    function plan(backup, callback) {
        core.request("driveBackupPlan", {
            "backup": backup
        }, callback);
    }

    function run(id) {
        core.request("driveBackupRun", {
            "backup": id
        });
    }

    function stop(id) {
        core.request("driveBackupStop", {
            "backup": id
        });
    }

    // Copies local `sources` once into the Drive folder `dest`; `then(job)`
    // runs when the job ends (or with a failed stand in if it never starts).
    function copy(sources, dest, then) {
        core.request("driveCopy", {
            "sources": sources,
            "dest": dest
        }, (ok, result) => {
            if (!ok) {
                if (then)
                    then({
                        "state": "failed",
                        "error": result
                    });
                return;
            }
            const next = Object.assign({}, drive.copies);
            next[result.job] = {
                "dest": dest,
                "after": then || null
            };
            drive.copies = next;
        });
    }

    // The account a driveCopy job copies to, or "" when it is not known.
    function copyLabel(jobId) {
        const entry = copies[jobId];
        return entry ? labelOf(Words.remoteOf(entry.dest)) : "";
    }

    // A `job` event.
    function jobUpdate(message) {
        const entry = copies[message.job];
        if (!entry || message.state === "running")
            return;
        if (message.state === "done")
            copied(message, copyLabel(message.job));
        if (entry.after)
            entry.after(message);
    }

    FileView {
        path: "/proc/sys/kernel/hostname"
        printErrors: false
        onLoaded: drive.hostname = text().trim()
    }

    DrivePacked {
        id: drivePacked

        core: drive.core
        backups: drive.backups
    }
}
