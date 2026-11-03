// The Google Drive rows of the Desk's menus: back up a folder or change its backup, copy once to an account, connect one.
import QtQuick
import qs.apps.files

QtObject {
    id: root

    // The Desk (FilesView): its overlays open the Drive sheets.
    required property var desk

    // The rows for the selected local `entries`, a separator first; only
    // "Connect Google account" while there is no account.
    function items(entries) {
        if (entries.some(e => !e.path.startsWith("/")))
            return [];
        const list = [
            {
                "separator": true
            }
        ];
        if (Files.drive.accounts.length === 0)
            return list.concat({
                "text": "Connect Google account",
                "glyph": FileIcons.google,
                "action": () => root.desk.overlays.openDriveConnect()
            });
        const one = entries.length === 1 && entries[0].dir ? entries[0] : null;
        const backup = one ? Files.drive.backupFor(one.path) : null;
        if (backup)
            list.push(...backupItems(backup, false));
        else if (one)
            list.push({
                "text": "Back up to Google Drive",
                "glyph": FileIcons.backup,
                "action": () => root.desk.overlays.openBackupSetup(one.path)
            });
        list.push(copyItem(entries));
        return list;
    }

    // A backup's rows; `inDrive` adds Show in Drive (the strip's menu).
    function backupItems(backup, inDrive) {
        const list = [
            {
                "text": "Back up now",
                "glyph": FileIcons.cloudUp,
                "enabled": !backup.status || backup.status.state !== "running",
                "action": () => root.desk.overlays.backUpNow(backup)
            },
            {
                "text": "Backup settings",
                "glyph": FileIcons.backup,
                "action": () => root.desk.overlays.openBackupSetup(backup)
            }
        ];
        if (inDrive)
            list.push({
                "text": "Show in Drive",
                "glyph": FileIcons.gdrive,
                "action": () => root.desk.navigate("drive:" + backup.remote + "/" + backup.dest)
            });
        list.push({
            "text": "Stop backing up",
            "glyph": FileIcons.cloudOff,
            "action": () => root.desk.overlays.stopBackingUp(backup)
        });
        return list;
    }

    function copyItem(entries) {
        const paths = entries.map(e => e.path);
        const one = entries.length === 1 ? entries[0] : null;
        const what = one ? one.name + (one.dir ? "" : ", " + Files.formatSize(one.size)) : entries.length + " items";
        return {
            "text": "Copy to Google Drive",
            "glyph": FileIcons.gdrive,
            "sub": () => [
                {
                    "header": "Copy " + what + ", once to"
                }
            ].concat(Files.drive.accounts.map(place => ({
                        "text": place.name,
                        "glyph": FileIcons.gdrive,
                        "shortcut": place.total > 0 ? Files.formatSize(place.free) + " free" : "",
                        "enabled": place.state !== "signedOut",
                        "action": () => root.desk.overlays.copyToDrive(paths, place.path)
                    })), {
                "separator": true
            }, {
                "text": "Choose a folder in Drive",
                "glyph": FileIcons.kinds.folder,
                "action": () => root.desk.overlays.copyToDrive(paths, "")
            })
        };
    }
}
