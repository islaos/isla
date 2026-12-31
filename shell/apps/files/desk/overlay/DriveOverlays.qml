// The Google Drive sheets (connect, backup setup, mirror dry run, folder picker) and the backup actions that open them.
import QtQuick
import qs.apps.files
import qs.apps.files.drive
import qs.apps.files.drive.setup
import "../../core/drive-words.js" as Words
import "../../../../services/i18n/fill.js" as Fill

// Fills the Desk, so the sheets cover the content pane like the others.
Item {
    id: drive

    // The Desk (FilesView) and the Desk's confirm sheet.
    required property var desk
    required property var confirm
    required property real paneX
    readonly property bool open: connectSheet.open || setupSheet.open || mirrorSheet.open || folderPicker.open

    // `action` ({text, run}) adds a button to the toast.
    signal notify(string text, var action)

    function connect() {
        connectSheet.connect();
    }

    function reconnect(remote) {
        connectSheet.reconnect(remote);
    }

    // A local folder's path sets up a new backup; a backup opens its settings.
    function setup(target) {
        if (typeof target === "string")
            setupSheet.start(target);
        else
            setupSheet.edit(target);
    }

    // Runs `backup` now; a Mirror shows its dry run first when it would
    // remove files (always after it stopped for too many).
    function backUpNow(backup) {
        const run = () => Files.drive.run(backup.id);
        if (backup.mode !== "mirror")
            run();
        else
            mirrorSheet.check(backup, (backup.status || {}).reason === "tooManyDeletes", run);
    }

    function stopBackingUp(backup) {
        const name = Files.baseName(backup.source);
        const label = Files.drive.labelOf(backup.remote);
        const kept = backup.mode === "packed" ? qsTrId("files.driveOverlays.nothingInDriveChangesIts").arg(label) : Fill.fill(qsTrId("files.driveOverlays.nothingInDriveChangesStays"), [backup.dest, label]);
        confirm.ask(qsTrId("files.driveOverlays.stopBackingUp").arg(name), kept, qsTrId("files.driveOverlays.stopBackingUp2"), () => Files.drive.remove(backup.id), backup.source);
    }

    // Copies `paths` once to the Drive folder `dest`, or to one picked
    // first when `dest` is "".
    function copyTo(paths, dest) {
        if (dest === "") {
            const first = Files.drive.accounts[0];
            folderPicker.pick(first ? first.device : "", "", qsTrId("files.driveOverlays.copyHere"), (remote, dir) => drive.copyTo(paths, Words.drivePath(remote, dir)));
            return;
        }
        const label = Files.drive.labelOf(Words.remoteOf(dest));
        Files.drive.copy(paths, dest, job => {
            if (job.state === "failed")
                drive.notify(Fill.fill(qsTrId("files.driveOverlays.couldNotCopyTo"), [label, Words.error(job.error, label)]), null);
        });
    }

    Connections {
        target: Files.drive

        function onFinished(backup) {
            if (!drive.desk.shown)
                return;
            const label = Files.drive.labelOf(backup.remote);
            const packed = backup.mode === "packed";
            drive.notify(Fill.fill(qsTrId("files.driveOverlays.backedUpTo"), [Files.baseName(backup.source), label]), {
                "text": packed ? qsTrId("files.driveOverlays.browseVersions") : qsTrId("files.driveOverlays.showInDrive"),
                "run": () => packed ? drive.desk.menus.driveMenu.browse(backup) : drive.desk.navigate(Words.drivePath(backup.remote, backup.dest))
            });
        }

        function onCopied(job, label) {
            if (drive.desk.shown)
                drive.notify(Fill.fill(qsTrId("files.driveOverlays.copiedTo"), [Words.files(job.totalFiles || job.files), label]), null);
        }
    }

    ConnectSheet {
        id: connectSheet

        paneX: drive.paneX
        onOpenChanged: if (!open)
            drive.desk.refocus()
    }

    SetupSheet {
        id: setupSheet

        paneX: drive.paneX
        mirror: mirrorSheet
        picker: folderPicker
        onOpenChanged: if (!open)
            drive.desk.refocus()
    }

    MirrorSheet {
        id: mirrorSheet

        paneX: drive.paneX
        onToast: text => drive.notify(text, null)
        onOpenChanged: if (!open)
            drive.desk.refocus()
    }

    FolderPicker {
        id: folderPicker

        paneX: drive.paneX
        onOpenChanged: if (!open)
            drive.desk.refocus()
    }
}
