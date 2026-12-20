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
            "text": "Show hidden files",
            "checked": IslaState.filesHidden,
            "glyph": FileIcons.eyeOff,
            "shortcut": "Ctrl H",
            "action": () => IslaState.setFilesPref("filesHidden", !IslaState.filesHidden)
        };
    }

    function selectAllItem() {
        return {
            "text": "Select all",
            "glyph": FileIcons.check,
            "shortcut": "Ctrl A",
            "enabled": desk.folder.entries.length > 0,
            "action": () => root.desk.selection.selectAll()
        };
    }

    function newFolderItem() {
        return {
            "text": "New folder",
            "glyph": FileIcons.newFolder,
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
                "text": "Copy folder path",
                "glyph": FileIcons.link,
                "action": () => root.desk.ops.copyPaths([root.desk.folder.path])
            }, {
                "text": "Properties",
                "glyph": FileIcons.info,
                "action": () => root.folderProperties()
            });
        return items;
    }

    function trashItems() {
        return [
            {
                "text": "Empty Trash",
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
                "text": "New empty file",
                "glyph": FileIcons.newFile,
                "action": () => root.desk.ops.newFile()
            },
            {
                "separator": true
            },
            {
                "text": "Paste",
                "glyph": FileIcons.paste,
                "shortcut": "Ctrl V",
                "enabled": Files.clip.paths.length > 0,
                "action": () => root.desk.ops.paste()
            },
            {
                "text": "Drop the shelf here",
                "glyph": FileIcons.shelf,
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
