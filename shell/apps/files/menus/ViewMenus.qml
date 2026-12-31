// The Desk's View options menu (sort, order, hidden files, preview size) and the pick's filter list.
import QtQuick
import qs.apps.files
import qs.services.state
import qs.ui

QtObject {
    id: root

    // The Desk (FilesView): its controllers and panels.
    required property var desk
    required property ContextMenu menu
    required property FolderItems folder

    // View options: the sort as checked rows, then hidden files.
    function openViewMenu(x, y) {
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
                "header": qsTrId("files.viewMenus.sortBy")
            },
            by("name", qsTrId("files.viewMenus.name")), by("modified", qsTrId("files.viewMenus.modified")), by("size", qsTrId("files.viewMenus.size")), by("kind", qsTrId("files.viewMenus.kind")),
            {
                "separator": true
            },
            {
                "text": qsTrId("files.viewMenus.ascending"),
                "checked": !desc,
                "action": () => IslaState.setFilesPref("filesSortDesc", false)
            },
            {
                "text": qsTrId("files.viewMenus.descending"),
                "checked": desc,
                "action": () => IslaState.setFilesPref("filesSortDesc", true)
            },
            {
                "separator": true
            },
            root.folder.hiddenItem()].concat(previewItems()));
    }

    // The size of the list's previews, where the folder has any.
    function previewItems() {
        const zoom = desk.zoom;
        if (!zoom.available)
            return [];
        return [
            {
                "separator": true
            },
            {
                "text": qsTrId("files.viewMenus.largerPreviews"),
                "glyph": FileIcons.plus,
                "shortcut": "Ctrl +" // i18n: not text
                ,
                "enabled": zoom.canGrow,
                "action": () => zoom.step("in")
            },
            {
                "text": qsTrId("files.viewMenus.smallerPreviews"),
                "glyph": FileIcons.minus,
                "shortcut": "Ctrl -" // i18n: not text
                ,
                "enabled": zoom.canShrink,
                "action": () => zoom.step("out")
            }
        ];
    }

    // The pick's filter list, right-aligned over the chip at (x, y) in the
    // Desk (MenuPanel: 236 wide, a 24 high header, 32 high rows, 12
    // padding).
    function openPickFilterMenu(x, y) {
        const pick = desk.pick;
        const items = [
            {
                "header": qsTrId("files.viewMenus.show")
            }
        ];
        pick.spec.filters.forEach((filter, i) => items.push({
                "text": filter.name || qsTrId("files.viewMenus.filter").arg(i + 1),
                "checked": pick.filter === i,
                "action": () => pick.filter = i
            }));
        if (pick.spec.filter < 0)
            items.push({
                "text": qsTrId("files.viewMenus.allFiles"),
                "checked": pick.filter < 0,
                "action": () => pick.filter = -1
            });
        menu.popup(x - 236, y - 24 - 32 * (items.length - 1) - 12 - 6, items);
    }
}
