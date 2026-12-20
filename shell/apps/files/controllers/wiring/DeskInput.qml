// The Desk's input controllers: opening, drag and drop, the file pick, the keys and the menus.
import QtQuick
import qs.apps.files.controllers
import qs.apps.files.menus

QtObject {
    id: input

    // The Desk (FilesView): its `deskFrame` and `overlays` too.
    required property var desk

    readonly property DeskOpener opener: DeskOpener {
        folder: input.desk.folder
        selection: input.desk.selection
        history: input.desk.history
        ops: input.desk.ops
        pick: input.pick
        onToast: text => input.desk.toast(text)
        onPreviewWanted: (files, index) => input.desk.overlays.quickLook.show(files, index)
        onPropertiesWanted: entry => input.desk.showProperties(entry)
    }
    readonly property DeskDnd dnd: DeskDnd {
        ops: input.desk.ops
        proxy: input.desk.overlays.dragProxy
        picking: input.pick.picking
    }
    readonly property DeskPick pick: DeskPick {
        screen: input.desk.outputName
        folder: input.desk.folder
        selection: input.desk.selection
        history: input.desk.history
        confirm: input.desk.overlays.confirm
        nameField: input.desk.deskFrame.pickBar.nameField
        onToast: text => input.desk.toast(text)
        onRequested: input.desk.takeRequests()
        onBegan: {
            input.desk.shelfOpen = false;
            input.desk.overlays.menu.close();
            input.desk.overlays.quickLook.hide();
        }
        onRefocusWanted: input.desk.refocus()
    }
    readonly property DeskKeys shortcuts: DeskKeys {
        desk: input.desk
        content: input.desk.deskFrame.content
        pathBar: input.desk.deskFrame.pathBar
    }
    readonly property DeskMenus menus: DeskMenus {
        desk: input.desk
        menu: input.desk.overlays.menu
    }
}
