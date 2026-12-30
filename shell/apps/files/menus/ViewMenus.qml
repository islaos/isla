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
                "header": "Sort by"
            },
            by("name", "Name"), by("modified", "Modified"), by("size", "Size"), by("kind", "Kind"),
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
                "text": "Larger previews",
                "glyph": FileIcons.plus,
                "shortcut": "Ctrl +",
                "enabled": zoom.canGrow,
                "action": () => zoom.step("in")
            },
            {
                "text": "Smaller previews",
                "glyph": FileIcons.minus,
                "shortcut": "Ctrl -",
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
