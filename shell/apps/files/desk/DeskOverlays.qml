// The Desk's overlays, innermost last: Quick Look, print, properties, confirm, conflict and Google Drive sheets, menus, drag proxy, toasts.
import QtQuick
import qs.apps.files
import qs.apps.files.drive
import qs.apps.files.drive.setup
import qs.apps.files.print
import qs.apps.files.quicklook
import qs.apps.files.sheets
import qs.ui
import "../core/drive-words.js" as Words

// Fills the Desk, so positions in it are positions in the Desk.
Item {
    id: overlays

    // The Desk (FilesView): its controllers and panels.
    required property var desk
    readonly property alias quickLook: quickLook
    readonly property alias printSheet: printSheet
    readonly property alias properties: properties
    readonly property alias confirm: confirm
    readonly property alias menu: menu
    readonly property alias dragProxy: proxy

    // `action` ({text, run}) adds a button to the toast.
    function toast(text, action) {
        toastBox.show(text, overlays.desk.folder.path, action);
    }

    // An overlay that has the keyboard is up.
    function holdsKeys() {
        return menu.open || quickLook.open || printSheet.open || properties.open || confirm.open || connectSheet.open || setupSheet.open || mirrorSheet.open || folderPicker.open;
    }

    // Names of the overlays that are up (for the dev harness).
    function openNames() {
        const up = [[quickLook.open, "quickLook"], [printSheet.open, "print"], [properties.open, "properties"], [confirm.open, "confirm"], [conflict.open, "conflict"], [connectSheet.open, "driveConnect"], [setupSheet.open, "driveSetup"], [mirrorSheet.open, "driveMirror"], [folderPicker.open, "driveFolder"], [menu.open, "menu"]];
        return up.filter(u => u[0]).map(u => u[1]);
    }

    function openDriveConnect() {
        connectSheet.connect();
    }

    function openDriveReconnect(remote) {
        connectSheet.reconnect(remote);
    }

    // A local folder's path sets up a new backup; a backup opens its
    // settings.
    function openBackupSetup(target) {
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
        const kept = backup.mode === "packed" ? "its versions stay in " + label + "'s packed backups." : backup.dest + " stays in " + label + ".";
        confirm.ask("Stop backing up " + name + "?", "Nothing in Drive changes: " + kept, "Stop backing up", () => Files.drive.remove(backup.id), backup.source);
    }

    // Copies `paths` once to the Drive folder `dest`, or to one picked
    // first when `dest` is "".
    function copyToDrive(paths, dest) {
        if (dest === "") {
            const first = Files.drive.accounts[0];
            folderPicker.pick(first ? first.device : "", "", "Copy here", (remote, dir) => overlays.copyToDrive(paths, Words.drivePath(remote, dir)));
            return;
        }
        const label = Files.drive.labelOf(Words.remoteOf(dest));
        Files.drive.copy(paths, dest, job => {
            if (job.state === "failed")
                overlays.toast("Could not copy to " + label + ": " + Words.error(job.error, label));
        });
    }

    Connections {
        target: Files.drive

        function onFinished(backup) {
            if (!overlays.desk.shown)
                return;
            const label = Files.drive.labelOf(backup.remote);
            const packed = backup.mode === "packed";
            overlays.toast(Files.baseName(backup.source) + " backed up to " + label, {
                "text": packed ? "Browse versions" : "Show in Drive",
                "run": () => packed ? overlays.desk.menus.driveMenu.browse(backup) : overlays.desk.navigate(Words.drivePath(backup.remote, backup.dest))
            });
        }

        function onCopied(job, label) {
            if (overlays.desk.shown)
                overlays.toast("Copied " + Words.count(job.totalFiles || job.files, "file", "files") + " to " + label);
        }
    }

    QuickLook {
        id: quickLook

        anchors.fill: parent
        z: 40
        onMoved: index => {
            const e = quickLook.entry;
            if (!e)
                return;
            const i = overlays.desk.folder.entries.findIndex(x => x.path === e.path);
            if (i >= 0)
                overlays.desk.selection.selectOnly(i);
        }
        onClosed: overlays.desk.refocus()
    }

    PrintSheet {
        id: printSheet

        anchors.fill: parent
        z: 45
        onClosed: overlays.desk.refocus()
    }

    PropertiesSheet {
        id: properties

        onOpenChanged: if (!open)
            overlays.desk.refocus()
    }

    ConfirmSheet {
        id: confirm

        onOpenChanged: if (!open)
            overlays.desk.refocus()
    }

    ConflictSheet {
        id: conflict

        job: overlays.desk.ops.conflictJob
        open: overlays.desk.shown && overlays.desk.ops.conflictJob !== null
        onOpenChanged: if (!open)
            overlays.desk.refocus()
    }

    ConnectSheet {
        id: connectSheet

        onOpenChanged: if (!open)
            overlays.desk.refocus()
    }

    SetupSheet {
        id: setupSheet

        mirror: mirrorSheet
        picker: folderPicker
        onOpenChanged: if (!open)
            overlays.desk.refocus()
    }

    MirrorSheet {
        id: mirrorSheet

        onToast: text => overlays.toast(text)
        onOpenChanged: if (!open)
            overlays.desk.refocus()
    }

    FolderPicker {
        id: folderPicker

        onOpenChanged: if (!open)
            overlays.desk.refocus()
    }

    ContextMenu {
        id: menu

        onClosed: overlays.desk.refocus()
    }

    DragProxy {
        id: proxy

        z: 100
        desk: overlays.desk
    }

    Toast {
        id: toastBox

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 54
        z: 90
    }
}
