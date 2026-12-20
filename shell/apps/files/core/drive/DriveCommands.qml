// The commands that change a backup: save, remove, dry run, run and stop.
import QtQuick

// The core's `driveBackup*` requests; what changes the list asks for it
// again.
DriveStore {
    id: commands

    // `callback(ok, savedBackupOrError)`.
    function save(backup, callback) {
        core.request("driveBackupSave", {
            "backup": backup
        }, (ok, result) => {
            if (ok)
                commands.refresh();
            if (callback)
                callback(ok, ok ? result.backup : result);
        });
    }

    function remove(id) {
        core.request("driveBackupRemove", {
            "backup": id
        }, ok => {
            if (ok)
                commands.refresh();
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
}
