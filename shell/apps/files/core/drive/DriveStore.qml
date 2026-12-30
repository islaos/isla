// The base of Files.drive: the backups as the core answers them, the accounts, and the names that go with them.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.core
import "../drive-words.js" as Words
import "../format.js" as Format

// Holds the backups as `driveBackups` answers them, asked again on
// `driveBackupsChanged`; the accounts are the `cloud` places. A manual run
// that ends done emits `finished`.
Scope {
    id: store

    required property CoreProcess core
    required property var places

    property var backups: []
    readonly property var accounts: places.filter(p => p.kind === "cloud")
    // Whether Packed can be chosen: the core has the repository password.
    property bool packedAvailable: false
    // This computer's name, for the default folder in Drive.
    property string hostname: ""

    signal finished(var backup)

    function refresh() {
        core.request("driveBackups", {}, (ok, result) => {
            if (ok) {
                store.packedAvailable = result.packed === true;
                store.take(result.backups || []);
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

    function defaultDest(localPath) {
        return "Backup/" + (hostname || "desktop") + "/" + Format.baseName(localPath); // i18n: not text
    }

    FileView {
        path: "/proc/sys/kernel/hostname"
        printErrors: false
        onLoaded: store.hostname = text().trim()
    }
}
