// Google Drive for Isla Files: the accounts, the folder backups with their badges, sign in, and the backup and copy commands.
import QtQuick
import qs.apps.files.core.drive
import qs.services.state
import "drive-tips.js" as Tips
import "format.js" as Format

// `Files.drive` (PROTOCOL.md, "Google Drive"). The layers under it each
// hold one concern: core/drive/DriveStore (the backups and accounts),
// DriveCommands, DriveSignIn and DriveCopies. This one adds what the
// folders show: badges, account states and the packed backups.
DriveCopies {
    id: drive

    // Packed backups' mounts and their paths (core/DrivePacked.qml).
    readonly property alias packed: drivePacked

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
            "tip": Tips.tip(backup, Format.baseName(localPath), labelOf(backup.remote), Format.formatSize)
        };
    }

    // "" or what the account's backups say: "running", "signedOut",
    // "uploadLimit", "offline" (the worst first).
    function accountState(remote) {
        const states = backups.filter(b => b.remote === remote).map(b => b.status || {});
        for (const want of ["signedOut", "uploadLimit", "offline"])
            if (states.some(s => s.reason === want && (s.state === "failed" || s.state === "waiting")))
                return want;
        return states.some(s => s.state === "running") ? "running" : ""; // i18n: not text
    }

    DrivePacked {
        id: drivePacked

        core: drive.core
        backups: drive.backups
    }
}
