// The Google Drive rows of the Desk's menus: back up a folder or change its backup, browse a packed one's versions, copy once, connect.
import QtQuick
import qs.apps.files

QtObject {
    id: root

    // The Desk (FilesView): its overlays open the Drive sheets.
    required property var desk

    // The rows for the selected local `entries`, a separator first; only
    // "Connect Google account" while there is no account.
    function items(entries) {
        if (entries.some(e => !e.path.startsWith("/") || Files.drive.isReadOnly(e.path)))
            return [];
        const list = [
            {
                "separator": true
            }
        ];
        if (Files.drive.accounts.length === 0)
            return list.concat({
                "text": qsTrId("files.driveMenu.connectGoogleAccount"),
                "glyph": FileIcons.google,
                "action": () => root.desk.overlays.drive.connect()
            });
        const one = entries.length === 1 && entries[0].dir ? entries[0] : null;
        const backup = one ? Files.drive.backupFor(one.path) : null;
        if (backup)
            list.push(...backupItems(backup, false));
        else if (one)
            list.push({
                "text": qsTrId("files.driveMenu.backUpToGoogleDrive"),
                "glyph": FileIcons.backup,
                "action": () => root.desk.overlays.drive.setup(one.path)
            });
        list.push(copyItem(entries));
        return list;
    }

    // A backup's rows; `inDrive` adds Show in Drive (the strip's menu). A
    // packed backup has Browse versions in both instead.
    function backupItems(backup, inDrive) {
        const list = [
            {
                "text": qsTrId("files.driveMenu.backUpNow"),
                "glyph": FileIcons.cloudUp,
                "enabled": !backup.status || backup.status.state !== "running",
                "action": () => root.desk.overlays.drive.backUpNow(backup)
            },
            {
                "text": qsTrId("files.driveMenu.backupSettings"),
                "glyph": FileIcons.backup,
                "action": () => root.desk.overlays.drive.setup(backup)
            }
        ];
        if (backup.mode === "packed")
            list.push({
                "text": qsTrId("files.driveMenu.browseVersions"),
                "glyph": FileIcons.restore,
                "action": () => root.browse(backup)
            });
        else if (inDrive)
            list.push({
                "text": qsTrId("files.driveMenu.showInDrive"),
                "glyph": FileIcons.gdrive,
                "action": () => root.desk.navigate("drive:" + backup.remote + "/" + backup.dest)
            });
        list.push({
            "text": qsTrId("files.driveMenu.stopBackingUp"),
            "glyph": FileIcons.cloudOff,
            "action": () => root.desk.overlays.drive.stopBackingUp(backup)
        });
        return list;
    }

    // A packed backup's latest version, once its account's mount is up.
    function browse(backup) {
        desk.history.navigatePacked(backup.remote, () => Files.drive.packedPathFor(backup));
    }

    function copyItem(entries) {
        const paths = entries.map(e => e.path);
        const one = entries.length === 1 ? entries[0] : null;
        const what = one ? one.name + (one.dir ? "" : ", " + Files.formatSize(one.size)) : qsTrId("files.driveMenu.nItemS", entries.length);
        return {
            "text": qsTrId("files.driveMenu.copyToGoogleDrive"),
            "glyph": FileIcons.gdrive,
            "sub": () => [
                    {
                        "header": qsTrId("files.driveMenu.copyOnceTo").arg(what)
                    }
                ].concat(Files.drive.accounts.map(place => ({
                            "text": place.name,
                            "glyph": FileIcons.gdrive,
                            "shortcut": place.total > 0 ? qsTrId("files.driveMenu.free").arg(Files.formatSize(place.free)) : "",
                            "enabled": place.state !== "signedOut",
                            "action": () => root.desk.overlays.drive.copyTo(paths, place.path)
                        })), {
                    "separator": true
                }, {
                    "text": qsTrId("files.driveMenu.chooseAFolderInDrive"),
                    "glyph": FileIcons.kinds.folder,
                    "action": () => root.desk.overlays.drive.copyTo(paths, "")
                })
        };
    }
}
