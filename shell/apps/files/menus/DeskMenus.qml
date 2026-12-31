// The Desk's menus: the item menu (ItemMenu), the folder's right-click menu, a bookmark's and a backup's (the View options and the pick filter list are in ViewMenus).
import QtQuick
import qs.apps.files
import qs.apps.files.drive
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

    // The folder's items, and the View options and pick filter menus.
    readonly property FolderItems folder: FolderItems {
        desk: root.desk
    }
    readonly property ViewMenus view: ViewMenus {
        desk: root.desk
        menu: root.menu
        folder: root.folder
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
                    "text": qsTrId("files.deskMenus.open"),
                    "glyph": FileIcons.open,
                    // i18n: not text
                    "shortcut": "Enter",
                    "action": () => root.desk.opener.openSelection()
                }
            ]);
        else if (entries.some(e => !e.dir))
            menu.popup(x, y, [itemMenu.quickLookItem()]);
    }

    // The menu on empty space, at (x, y) in the Desk.
    function openFolderMenu(x, y) {
        menu.popup(x, y, desk.pick.picking ? folder.pickItems() : folder.items());
    }

    // A bookmark's menu in the sidebar, at (x, y) in the Desk.
    function openBookmarkMenu(x, y, place) {
        menu.popup(x, y, [
            {
                "text": qsTrId("files.deskMenus.removeFromSidebar"),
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
            "text": qsTrId("files.deskMenus.addToSidebar"),
            "glyph": FileIcons.bookmarkAdd,
            "action": () => root.desk.ops.setBookmark(path, true)
        };
    }
}
