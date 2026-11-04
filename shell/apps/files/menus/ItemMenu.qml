// The Desk's right-click menu on selected files: open, Open with, archives, clipboard, shelf, Google Drive, rename, trash.
import QtQuick
import qs.apps.files
import qs.ui

QtObject {
    id: root

    // The Desk (FilesView): its controllers and panels.
    required property var desk
    required property ContextMenu menu

    // The Open with submenu's apps for the file the menu is about.
    property var apps: null

    // The menu for the selection, at (x, y) in the Desk.
    function open(x, y) {
        const entries = desk.selection.entries();
        if (entries.length === 0)
            return;
        if (desk.pick.picking)
            menu.popup(x, y, pickItems(entries));
        else if (desk.folder.isTrash)
            menu.popup(x, y, trashItems(entries));
        else
            menu.popup(x, y, fileItems(entries));
    }

    function separator() {
        return {
            "separator": true
        };
    }

    function quickLookItem() {
        return {
            "text": "Quick Look",
            "glyph": FileIcons.eye,
            "shortcut": "Space",
            "action": () => root.desk.opener.previewSelection()
        };
    }

    function copyPathItem(paths) {
        return {
            "text": paths.length === 1 ? "Copy path" : "Copy paths",
            "glyph": FileIcons.link,
            "shortcut": "Ctrl Shift C",
            "action": () => root.desk.ops.copyPaths(paths)
        };
    }

    function propertiesItem(one, shortcut) {
        return {
            "text": "Properties",
            "glyph": FileIcons.info,
            "enabled": one !== null,
            "shortcut": shortcut,
            "action": () => root.desk.showProperties(one)
        };
    }

    function pickItems(entries) {
        const one = entries.length === 1 ? entries[0] : null;
        const items = [
            {
                "text": one && one.dir ? "Open" : desk.pick.acceptLabel,
                "glyph": one && one.dir ? FileIcons.open : FileIcons.check,
                "shortcut": "Enter",
                "action": () => root.desk.opener.openSelection()
            }
        ];
        if (entries.some(e => !e.dir))
            items.push(quickLookItem());
        items.push(separator(), copyPathItem(entries.map(e => e.path)), propertiesItem(one, "Alt Enter"));
        return items;
    }

    function trashItems(entries) {
        const paths = entries.map(e => e.path);
        return [
            {
                "text": "Restore",
                "glyph": FileIcons.restore,
                "action": () => root.desk.ops.restore(paths)
            },
            {
                "text": "Delete forever",
                "glyph": FileIcons.deleteForever,
                "shortcut": "Del",
                "danger": true,
                "action": () => root.desk.ops.deleteForever(paths)
            },
            separator(),
            propertiesItem(entries.length === 1 ? entries[0] : null, "")
        ];
    }

    // A packed backup's files only copy out (Files.drive.isReadOnly).
    function fileItems(entries) {
        const paths = entries.map(e => e.path);
        const files = entries.filter(e => !e.dir);
        const one = entries.length === 1 ? entries[0] : null;
        const edits = !paths.some(p => Files.drive.isReadOnly(p));
        const items = [];
        items.push(...openItems(one, files, items));
        items.push(...archiveItems(entries, files, paths), ...clipItems(one, files, paths, edits));
        items.push(...desk.menus.driveMenu.items(entries), ...editItems(one, paths, edits));
        return items;
    }

    // `items` is the whole menu, so a late answer about apps only fills
    // the submenu of the menu that asked.
    function openItems(one, files, items) {
        const list = [
            {
                "text": "Open",
                "glyph": FileIcons.open,
                "shortcut": "Enter",
                "action": () => root.desk.opener.openSelection()
            }
        ];
        if (one && !one.dir)
            list.push(openWithItem(one.path, items));
        if (files.length)
            list.push(quickLookItem());
        return list;
    }

    function openWithItem(path, items) {
        apps = null;
        Files.request("apps", {
            "path": path
        }, (ok, result) => {
            if (ok && root.menu.open && root.menu.items === items) {
                root.apps = result;
                root.menu.refreshSub();
            }
        });
        return {
            "text": "Open with",
            "glyph": FileIcons.share,
            "sub": () => root.appItems(path)
        };
    }

    function appItems(path) {
        const result = apps;
        if (!result)
            return [
                {
                    "header": "Looking for apps\u2026"
                }
            ];
        if (result.apps.length === 0)
            return [
                {
                    "header": "No app opens " + result.mime
                }
            ];
        const items = [
            {
                "header": result.mime
            }
        ];
        for (const app of result.apps)
            items.push({
                "text": app.name,
                "glyph": FileIcons.open,
                "shortcut": app["default"] ? "default" : "",
                "action": () => root.desk.openPaths([path], app.id)
            });
        return items;
    }

    // Archives: unpack (all selected are archives) and pack anything.
    function archiveItems(entries, files, paths) {
        const unpack = files.length === entries.length && files.every(e => e.kind === "archive" && !Files.drive.isReadOnly(e.path));
        const write = desk.ops.canWrite();
        const list = unpack || write ? [separator()] : [];
        if (unpack)
            list.push({
                "text": "Extract here",
                "glyph": FileIcons.kinds.archive,
                "action": () => root.desk.ops.extract(paths, "smart")
            }, {
                "text": "Extract to folder",
                "glyph": FileIcons.newFolder,
                "action": () => root.desk.ops.extract(paths, "folder")
            });
        if (write)
            list.push({
                "text": "Compress",
                "glyph": FileIcons.kinds.archive,
                "sub": () => [
                    {
                        "text": "Zip archive",
                        "glyph": FileIcons.kinds.archive,
                        "shortcut": ".zip",
                        "action": () => root.desk.ops.compress(paths, "zip")
                    },
                    {
                        "text": "Tar archive",
                        "glyph": FileIcons.kinds.archive,
                        "shortcut": ".tar.gz",
                        "action": () => root.desk.ops.compress(paths, "tar.gz")
                    }
                ]
            });
        return list;
    }

    function clipItems(one, files, paths, edits) {
        const list = [separator(),
            {
                "text": "Copy",
                "glyph": FileIcons.copy,
                "shortcut": "Ctrl C",
                "action": () => root.desk.ops.copySelection(false)
            },
            {
                "text": "Cut",
                "glyph": FileIcons.cut,
                "shortcut": "Ctrl X",
                "enabled": edits,
                "action": () => root.desk.ops.copySelection(true)
            }
        ];
        if (one && one.dir && Files.clip.paths.length && edits)
            list.push({
                "text": "Paste into folder",
                "glyph": FileIcons.paste,
                "action": () => root.desk.ops.paste(one.path)
            });
        list.push(copyPathItem(paths), {
            "text": "Add to shelf",
            "glyph": FileIcons.shelf,
            "shortcut": "Ctrl D",
            "action": () => root.desk.ops.addToShelf(paths)
        });
        const sidebar = one && one.dir ? desk.menus.addToSidebarItem(one.path) : null;
        if (sidebar)
            list.push(sidebar);
        if (files.length)
            list.push({
                "text": "Print",
                "glyph": FileIcons.printer,
                "shortcut": "Ctrl P",
                "action": () => root.desk.printPaths(files.map(e => e.path))
            });
        return list;
    }

    function editItems(one, paths, edits) {
        const list = [separator()];
        if (one && edits)
            list.push({
                "text": "Rename",
                "glyph": FileIcons.rename,
                "shortcut": "F2",
                "action": () => root.desk.rename.start()
            });
        if (edits)
            list.push({
                "text": "Move to Trash",
                "glyph": FileIcons.trash,
                "shortcut": "Del",
                "danger": true,
                "action": () => root.desk.ops.trash(paths)
            }, separator());
        list.push(propertiesItem(one, "Alt Enter"));
        return list;
    }
}
