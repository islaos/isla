// The Desk's overlays, innermost last: Quick Look, print, properties, confirm and conflict sheets, menus, drag proxy, toasts.
import QtQuick
import qs.apps.files.print
import qs.apps.files.quicklook
import qs.apps.files.sheets
import qs.ui

// Fills the Desk, so positions in it are positions in the Desk.
Item {
    id: overlays

    // The Desk (FilesView): its controllers and panels.
    required property var desk
    readonly property alias quickLook: quickLook
    readonly property alias printSheet: printSheet
    readonly property alias properties: properties
    readonly property alias confirm: confirm
    readonly property alias menu: menu
    readonly property alias dragProxy: proxy

    function toast(text) {
        toastBox.show(text, overlays.desk.folder.path);
    }

    // An overlay that has the keyboard is up.
    function holdsKeys() {
        return menu.open || quickLook.open || printSheet.open || properties.open || confirm.open;
    }

    // Names of the overlays that are up (for the dev harness).
    function openNames() {
        const up = [[quickLook.open, "quickLook"], [printSheet.open, "print"], [properties.open, "properties"], [confirm.open, "confirm"], [conflict.open, "conflict"], [menu.open, "menu"]];
        return up.filter(u => u[0]).map(u => u[1]);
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

        onOpenChanged: if (!open)
            overlays.desk.refocus()
    }

    ConfirmSheet {
        id: confirm

        onOpenChanged: if (!open)
            overlays.desk.refocus()
    }

    ConflictSheet {
        id: conflict

        job: overlays.desk.ops.conflictJob
        open: overlays.desk.shown && overlays.desk.ops.conflictJob !== null
        onOpenChanged: if (!open)
            overlays.desk.refocus()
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
