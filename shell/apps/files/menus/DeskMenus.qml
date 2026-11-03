// The Desk's menus: the item menu (ItemMenu), the folder's right-click menu, a bookmark's, a backup's, Sort, and a pick's filter list.
import QtQuick
import qs.apps.files
import qs.apps.files.drive
import qs.services.state
import qs.ui

QtObject {
    id: root

    // The Desk (FilesView): its controllers and panels.
    required property var desk
    required property ContextMenu menu

    readonly property ItemMenu itemMenu: ItemMenu {
        desk: root.desk
        menu: root.menu
    }

    // The Google Drive rows (ItemMenu's and a backup strip's).
    readonly property DriveMenu driveMenu: DriveMenu {
        desk: root.desk
    }

    // In a Drive folder folders open and files preview: no app opens them.
    function openItemMenu(x, y) {
        if (!desk.folder.isDrive) {
            itemMenu.open(x, y);
            return;
        }
        const entries = desk.selection.entries();
        if (entries.length === 1 && entries[0].dir)
            menu.popup(x, y, [
                {
                    "text": "Open",
                    "glyph": FileIcons.open,
                    "shortcut": "Enter",
                    "action": () => root.desk.opener.openSelection()
                }
            ]);
        else if (entries.some(e => !e.dir))
            menu.popup(x, y, [itemMenu.quickLookItem()]);
    }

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

    // The menu on empty space, at (x, y) in the Desk.
    function openFolderMenu(x, y) {
        menu.popup(x, y, desk.pick.picking ? pickFolderItems() : folderItems());
    }

    // A bookmark's menu in the sidebar, at (x, y) in the Desk.
    function openBookmarkMenu(x, y, place) {
        menu.popup(x, y, [
            {
                "text": "Remove from sidebar",
                "glyph": FileIcons.bookmarkRemove,
                "action": () => root.desk.ops.setBookmark(place.path, false)
            }
        ]);
    }

    // A backup strip's menu, at (x, y) in the Desk.
    function openBackupMenu(x, y, backup) {
        menu.popup(x, y, driveMenu.backupItems(backup, true));
    }

    // The item menu's "Add to sidebar" for the folder at `path`, or null
    // when the sidebar already shows it.
    function addToSidebarItem(path) {
        if (Files.places.some(p => p.path === path))
            return null;
        return {
            "text": "Add to sidebar",
            "glyph": FileIcons.bookmarkAdd,
            "action": () => root.desk.ops.setBookmark(path, true)
        };
    }

    function pickFolderItems() {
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

    function folderItems() {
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

    function openSortMenu(x, y) {
        const key = IslaState.filesSort;
        const desc = IslaState.filesSortDesc;
        const by = (k, label) => ({
                "text": label,
                "checked": key === k,
                "action": () => {
                    IslaState.setFilesPref("filesSort", k);
                }
            });
        menu.popup(x, y, [
            {
                "header": "Sort by"
            },
            by("name", "Name"),
            by("modified", "Modified"),
            by("size", "Size"),
            by("kind", "Kind"),
            {
                "separator": true
            },
            {
                "text": "Ascending",
                "checked": !desc,
                "action": () => IslaState.setFilesPref("filesSortDesc", false)
            },
            {
                "text": "Descending",
                "checked": desc,
                "action": () => IslaState.setFilesPref("filesSortDesc", true)
            }
        ]);
    }

    // The pick's filter list, right-aligned over the chip at (x, y) in the
    // Desk (MenuPanel: 236 wide, a 24 high header, 32 high rows, 12
    // padding).
    function openPickFilterMenu(x, y) {
        const pick = desk.pick;
        const items = [
            {
                "header": "Show"
            }
        ];
        pick.spec.filters.forEach((filter, i) => items.push({
                "text": filter.name || "Filter " + (i + 1),
                "checked": pick.filter === i,
                "action": () => pick.filter = i
            }));
        if (pick.spec.filter < 0)
            items.push({
                "text": "All files",
                "checked": pick.filter < 0,
                "action": () => pick.filter = -1
            });
        menu.popup(x - 236, y - 24 - 32 * (items.length - 1) - 12 - 6, items);
    }
}
