// The item menu's archive, clipboard/shelf/print and rename/trash/properties rows.
import QtQuick
import qs.apps.files
import qs.ui

QtObject {
    id: root

    // The Desk (FilesView) and the shared rows (ItemMenuBasics).
    required property var desk
    required property var basics

    // Archives: unpack (all selected are archives) and pack anything.
    function archiveItems(entries, files, paths) {
        const unpack = files.length === entries.length && files.every(e => e.kind === "archive" && !Files.drive.isReadOnly(e.path));
        const write = desk.ops.canWrite();
        const list = unpack || write ? [basics.separator()] : [];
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
        const list = [basics.separator(),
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
        list.push(basics.copyPathItem(paths), {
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
        const list = [basics.separator()];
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
            }, basics.separator());
        list.push(basics.propertiesItem(one, "Alt Enter"));
        return list;
    }
}
