// The Desk's overlays, innermost last: Quick Look, print, properties, confirm, conflict and Google Drive sheets, menus, drag proxy, toasts.
import QtQuick
import qs.apps.files
import qs.apps.files.desk.overlay
import qs.apps.files.print
import qs.apps.files.quicklook
import qs.apps.files.sheets
import qs.ui

// Fills the Desk, so positions in it are positions in the Desk.
Item {
    id: overlays

    // The Desk (FilesView): its controllers and panels.
    required property var desk
    // Where the content pane starts: the sheets cover the pane only.
    readonly property real paneX: desk.sidebarWidth + 16
    readonly property alias quickLook: quickLook
    readonly property alias printSheet: printSheet
    readonly property alias properties: properties
    readonly property alias confirm: confirm
    readonly property alias menu: menu
    readonly property alias dragProxy: proxy
    // Google Drive: its sheets and the backup actions that open them.
    readonly property alias drive: drive

    // `action` ({text, run}) adds a button to the toast.
    function toast(text, action) {
        toastBox.show(text, overlays.desk.folder.path, action);
    }

    // An overlay that has the keyboard is up.
    function holdsKeys() {
        return menu.open || quickLook.open || printSheet.open || properties.open || confirm.open || drive.open;
    }

    // Names of the overlays that are up (for the dev harness).
    function openNames() {
        const up = [[quickLook.open, "quickLook"], [printSheet.open, "print"], [properties.open, "properties"], [confirm.open, "confirm"], [conflict.open, "conflict"], [menu.open, "menu"]];
        return up.filter(u => u[0]).map(u => u[1]).concat(drive.openNames());
    }

    QuickLook {
        id: quickLook

        anchors.fill: parent
        z: 40
        onMoved: index => {
            const e = quickLook.entry;
            if (!e)
                return;
            const i = overlays.desk.folder.entries.findIndex(x => x.path === e.path);
            if (i >= 0)
                overlays.desk.selection.selectOnly(i);
        }
        onClosed: overlays.desk.refocus()
    }

    PrintSheet {
        id: printSheet

        anchors.fill: parent
        z: 45
        onClosed: overlays.desk.refocus()
    }

    PropertiesSheet {
        id: properties

        paneX: overlays.paneX
        onOpenChanged: if (!open)
            overlays.desk.refocus()
    }

    ConfirmSheet {
        id: confirm

        paneX: overlays.paneX
        onOpenChanged: if (!open)
            overlays.desk.refocus()
    }

    ConflictSheet {
        id: conflict

        paneX: overlays.paneX
        job: overlays.desk.ops.conflictJob
        open: overlays.desk.shown && overlays.desk.ops.conflictJob !== null
        onOpenChanged: if (!open)
            overlays.desk.refocus()
    }

    DriveOverlays {
        id: drive

        anchors.fill: parent
        desk: overlays.desk
        confirm: confirm
        paneX: overlays.paneX
        onNotify: (text, action) => overlays.toast(text, action)
    }

    ContextMenu {
        id: menu

        onClosed: overlays.desk.refocus()
    }

    DragProxy {
        id: proxy

        z: 100
        desk: overlays.desk
    }

    Toast {
        id: toastBox

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 54
        z: 90
    }
}
