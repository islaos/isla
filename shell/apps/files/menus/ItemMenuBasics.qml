// The item menu's shared rows (Quick Look, Copy path, Properties) and its two special menus: picking and Trash.
import QtQuick
import qs.apps.files
import qs.ui

QtObject {
    id: root

    // The Desk (FilesView): its controllers and panels.
    required property var desk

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
}
