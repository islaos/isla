// The Desk's data controllers: the folder, the selection, the history, renames and the file operations.
import QtQuick
import qs.apps.files.controllers
import qs.apps.files.controllers.zoom
import qs.apps.files.browser
import qs.services.state

QtObject {
    id: core

    // The Desk (FilesView): its `deskFrame` and `overlays` too.
    required property var desk

    readonly property FolderModel folder: FolderModel {
        hidden: IslaState.filesHidden
        sortKey: IslaState.filesSort
        sortDesc: IslaState.filesSortDesc
        filter: core.desk.pick.listFilter
        onLoaded: reload => core.history.folderLoaded(reload)
    }
    readonly property DeskZoom zoom: DeskZoom {
        folder: core.folder
        listing: IslaState.filesView !== "grid" && !core.desk.searching && !core.desk.scanning
    }
    readonly property DeskSelection selection: DeskSelection {
        folder: core.folder
        single: core.desk.pick.picking && !core.desk.pick.many
    }
    readonly property DeskHistory history: DeskHistory {
        folder: core.folder
        selection: core.selection
        rename: core.rename
        scroller: core.desk.deskFrame.content.activeView
        watching: core.desk.shown
        onLeaving: {
            core.desk.searching = false;
            core.desk.scanning = false;
        }
        onPropertiesWanted: entry => core.desk.showProperties(entry)
        onToast: text => core.desk.toast(text)
    }
    readonly property DeskRename rename: DeskRename {
        folder: core.folder
        selection: core.selection
        history: core.history
        onToast: text => core.desk.toast(text)
        onFinished: core.desk.refocus()
    }
    readonly property DeskOps ops: DeskOps {
        folder: core.folder
        selection: core.selection
        history: core.history
        confirm: core.desk.overlays.confirm
        picking: core.desk.pick.picking
        shown: core.desk.shown
        onToast: text => core.desk.toast(text)
    }
}
