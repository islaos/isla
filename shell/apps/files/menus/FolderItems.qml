// The Desk's folder menu: what a right click on empty space offers, in a Drive folder, the Trash, a pick, or a folder you can write to.
import QtQuick
import qs.apps.files
import qs.services.state

QtObject {
    id: root

    // The Desk (FilesView): its controllers and panels.
    required property var desk

    function hiddenItem() {
        return {
            "text": qsTrId("files.folderItems.showHiddenFiles"),
            "checked": IslaState.filesHidden,
            "glyph": FileIcons.eyeOff,
            // i18n: not text
            "shortcut": "Ctrl H",
            "action": () => IslaState.setFilesPref("filesHidden", !IslaState.filesHidden)
        };
    }

    function selectAllItem() {
        return {
            "text": qsTrId("files.folderItems.selectAll"),
            "glyph": FileIcons.check,
            // i18n: not text
            "shortcut": "Ctrl A",
            "enabled": desk.folder.entries.length > 0,
            "action": () => root.desk.selection.selectAll()
        };
    }

    function newFolderItem() {
        return {
            "text": qsTrId("files.folderItems.newFolder"),
            "glyph": FileIcons.newFolder,
            // i18n: not text
            "shortcut": "Ctrl Shift N",
            "action": () => root.desk.ops.newFolder()
        };
    }

    function pickItems() {
        const pick = desk.pick;
        const items = [];
        if ((pick.save || pick.folders) && desk.ops.canWrite())
            items.push(newFolderItem(), {
                "separator": true
            });
        items.push(hiddenItem());
        if (pick.many)
            items.push(selectAllItem());
        return items;
    }

    function items() {
        const items = desk.folder.isTrash ? trashItems() : (desk.ops.canWrite() ? editItems() : (desk.folder.isDrive && desk.ops.canMakeFolder() ? [newFolderItem()] : []));
        if (items.length)
            items.push({
                "separator": true
            });
        items.push(hiddenItem(), selectAllItem());
        if (desk.ops.canWrite())
            items.push({
                "separator": true
            }, {
                "text": qsTrId("files.folderItems.copyFolderPath"),
                "glyph": FileIcons.link,
                "action": () => root.desk.ops.copyPaths([root.desk.folder.path])
            }, {
                "text": qsTrId("files.folderItems.properties"),
                "glyph": FileIcons.info,
                "action": () => root.folderProperties()
            });
        return items;
    }

    function trashItems() {
        return [
            {
                "text": qsTrId("files.folderItems.emptyTrash"),
                "glyph": FileIcons.deleteForever,
                "danger": true,
                "enabled": desk.folder.entries.length > 0,
                "action": () => root.desk.ops.emptyTrash()
            }
        ];
    }

    function editItems() {
        return [newFolderItem(),
            {
                "text": qsTrId("files.folderItems.newEmptyFile"),
                "glyph": FileIcons.newFile,
                "action": () => root.desk.ops.newFile()
            },
            {
                "separator": true
            },
            {
                "text": qsTrId("files.folderItems.paste"),
                "glyph": FileIcons.paste,
                // i18n: not text
                "shortcut": "Ctrl V",
                "enabled": Files.clip.paths.length > 0,
                "action": () => root.desk.ops.paste()
            },
            {
                "text": qsTrId("files.folderItems.dropTheShelfHere"),
                "glyph": FileIcons.shelf,
                // i18n: not text
                "shortcut": "Ctrl Shift V",
                "enabled": Files.shelf.length > 0,
                "action": () => root.desk.ops.dropShelf(false)
            }
        ];
    }

    function folderProperties() {
        Files.request("stat", {
            "path": desk.folder.path
        }, (ok, result) => {
            if (ok)
                root.desk.showProperties(result);
        });
    }
}
