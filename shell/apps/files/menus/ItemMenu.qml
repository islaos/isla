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

    readonly property ItemMenuBasics basics: ItemMenuBasics {
        desk: root.desk
    }
    readonly property ItemMenuEdit editing: ItemMenuEdit {
        desk: root.desk
        basics: root.basics
    }

    function quickLookItem() {
        return basics.quickLookItem();
    }

    // The menu for the selection, at (x, y) in the Desk.
    function open(x, y) {
        const entries = desk.selection.entries();
        if (entries.length === 0)
            return;
        if (desk.pick.picking)
            menu.popup(x, y, basics.pickItems(entries));
        else if (desk.folder.isTrash)
            menu.popup(x, y, basics.trashItems(entries));
        else
            menu.popup(x, y, fileItems(entries));
    }

    // A packed backup's files only copy out (Files.drive.isReadOnly).
    function fileItems(entries) {
        const paths = entries.map(e => e.path);
        const files = entries.filter(e => !e.dir);
        const one = entries.length === 1 ? entries[0] : null;
        const edits = !paths.some(p => Files.drive.isReadOnly(p));
        const items = [];
        items.push(...openItems(one, files, items));
        items.push(...editing.archiveItems(entries, files, paths), ...editing.clipItems(one, files, paths, edits));
        items.push(...desk.menus.driveMenu.items(entries), ...editing.editItems(one, paths, edits));
        return items;
    }

    // `items` is the whole menu, so a late answer about apps only fills
    // the submenu of the menu that asked.
    function openItems(one, files, items) {
        const list = [
            {
                "text": qsTrId("files.itemMenu.open"),
                "glyph": FileIcons.open,
                // i18n: not text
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
            "text": qsTrId("files.itemMenu.openWith"),
            "glyph": FileIcons.share,
            "sub": () => root.appItems(path)
        };
    }

    function appItems(path) {
        const result = apps;
        if (!result)
            return [
                {
                    "header": qsTrId("files.itemMenu.lookingForApps")
                }
            ];
        if (result.apps.length === 0)
            return [
                {
                    "header": qsTrId("files.itemMenu.noAppOpens").arg(result.mime)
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
}
