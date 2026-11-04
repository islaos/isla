// Isla Files, the Desk: the file manager activity that wires the Desk's controllers to its frame and overlays.
import QtQuick
import Quickshell
import qs.apps.files.browser
import qs.apps.files.controllers
import qs.apps.files.desk
import qs.apps.files.menus
import qs.pill
import qs.services.state

// Isla Files: the Desk (mock concept 5), opened from IPC (toggleFiles,
// Super+E). The pill grows into a 1040x680 window on a 1440p monitor,
// scaled with the monitor's logical height (never below 0.85): places on
// the left, a toolbar with history, path bar, view and sort over the list
// or grid, jobs and a status line at the bottom. Typing anywhere searches
// (SearchPanel), Ctrl+Shift+S shows the shelf (ShelfPanel), Space opens
// Quick Look, Ctrl+P prints.
//
// Everything that touches files goes through the core (Files.request).
// The view is the `desk` its parts get: the controllers below hold the
// folder, selection, history, operations, drag, pick, keys and menus;
// DeskFrame draws them and DeskOverlays holds the sheets over them. The
// functions here are the small interface the panels call.
Activity {
    id: view

    required property ShellScreen output
    // The monitor's name and size, kept as they were once it goes away
    // (each reads itself), until the island under this view goes too.
    readonly property string outputName: output ? output.name : outputName
    readonly property int outputWidth: output ? output.width : outputWidth
    readonly property int outputHeight: output ? output.height : outputHeight

    readonly property int baseWidth: 1040
    readonly property int baseHeight: 680
    // Writable so the dev harness can try other monitor sizes. The island
    // scales it by the interface size (Theme.ui); it still fits the
    // monitor then.
    property real factor: Math.min(Math.max(0.85, outputHeight / 1440), outputWidth * 0.9 / Theme.ui / baseWidth, outputHeight * 0.85 / Theme.ui / baseHeight)
    readonly property int sidebarWidth: Math.round(200 * Math.min(1, factor))
    readonly property int shelfWidth: Math.round(300 * Math.min(1, factor))

    // What is up over or beside the listing.
    property bool searching: false
    property bool scanning: false
    property bool shelfOpen: false

    readonly property bool contentFocused: frame.content.activeFocus
    readonly property Item dragProxy: overlays.dragProxy
    // The sheets and menus over the Desk (the Google Drive sheets open
    // through it).
    readonly property alias overlays: overlays

    readonly property FolderModel folder: FolderModel {
        hidden: IslaState.filesHidden
        sortKey: IslaState.filesSort
        sortDesc: IslaState.filesSortDesc
        filter: view.pick.listFilter
        onLoaded: reload => view.history.folderLoaded(reload)
    }
    readonly property DeskSelection selection: DeskSelection {
        folder: view.folder
        single: view.pick.picking && !view.pick.many
    }
    readonly property DeskHistory history: DeskHistory {
        folder: view.folder
        selection: view.selection
        rename: view.rename
        scroller: frame.content.activeView
        watching: view.shown
        onLeaving: {
            view.searching = false;
            view.scanning = false;
        }
        onPropertiesWanted: entry => view.showProperties(entry)
        onToast: text => view.toast(text)
    }
    readonly property DeskRename rename: DeskRename {
        folder: view.folder
        selection: view.selection
        history: view.history
        onToast: text => view.toast(text)
        onFinished: view.refocus()
    }
    readonly property DeskOps ops: DeskOps {
        folder: view.folder
        selection: view.selection
        history: view.history
        confirm: overlays.confirm
        picking: view.pick.picking
        shown: view.shown
        onToast: text => view.toast(text)
    }
    readonly property DeskOpener opener: DeskOpener {
        folder: view.folder
        selection: view.selection
        history: view.history
        ops: view.ops
        pick: view.pick
        onToast: text => view.toast(text)
        onPreviewWanted: (files, index) => overlays.quickLook.show(files, index)
        onPropertiesWanted: entry => view.showProperties(entry)
    }
    readonly property DeskDnd dnd: DeskDnd {
        ops: view.ops
        proxy: overlays.dragProxy
        picking: view.pick.picking
    }
    readonly property DeskPick pick: DeskPick {
        screen: view.outputName
        folder: view.folder
        selection: view.selection
        history: view.history
        confirm: overlays.confirm
        nameField: frame.pickBar.nameField
        onToast: text => view.toast(text)
        onRequested: view.takeRequests()
        onBegan: {
            view.shelfOpen = false;
            overlays.menu.close();
            overlays.quickLook.hide();
        }
        onRefocusWanted: view.refocus()
    }
    readonly property DeskKeys shortcuts: DeskKeys {
        desk: view
        content: frame.content
        pathBar: frame.pathBar
    }
    readonly property DeskMenus menus: DeskMenus {
        desk: view
        menu: overlays.menu
    }

    name: "files"
    priority: 95
    keyboard: true
    canKeepOpen: true
    radius: 28
    wanted: IslaState.filesScreen === outputName
    implicitWidth: Math.round(baseWidth * factor)
    implicitHeight: Math.round(baseHeight * factor)
    onDismissRequested: IslaState.closeFiles()

    onShownChanged: {
        if (!shown)
            return;
        Files.start();
        if (takeRequests())
            return;
        if (folder.path === "")
            history.navigate(history.lastPath || Files.home);
        else
            history.refresh();
        refocus();
    }

    Connections {
        target: Files

        function onShowingChanged() {
            view.takeRequests();
        }
    }

    function takeRequests() {
        if (!shown)
            return false;
        if (pick.picking && pick.begin())
            return true;
        const request = Files.showing;
        if (!request || request.screen !== outputName)
            return false;
        Files.showing = null;
        history.show(request);
        refocus();
        return true;
    }

    function navigate(path) {
        history.navigate(path);
    }

    function showInFolder(path) {
        history.showInFolder(path);
    }

    function openPaths(paths, app) {
        opener.openPaths(paths, app);
    }

    function quickLookEntries(entries, index) {
        opener.preview(entries, index);
    }

    function printPaths(paths) {
        if (!pick.picking && paths.length)
            overlays.printSheet.show(paths);
    }

    function showProperties(entry) {
        if (entry)
            overlays.properties.show(entry);
    }

    function toast(text) {
        overlays.toast(text);
    }

    function openSearch(text) {
        scanning = false;
        rename.path = "";
        searching = true;
        frame.content.search.begin(text);
    }

    function closeSearch() {
        searching = false;
        frame.content.search.stop();
        refocus();
    }

    function openScanner() {
        if (pick.picking)
            return;
        searching = false;
        scanning = true;
    }

    // Names of the overlays that are up (for the dev harness).
    function openOverlays() {
        return (searching ? ["search"] : []).concat(scanning ? ["scan"] : [], overlays.openNames());
    }

    function focusContent() {
        if (!searching)
            frame.content.forceActiveFocus();
    }

    // Gives the keyboard back to the search field or the listing once an
    // overlay or inline editor is gone. Deferred: the item that had focus
    // is often being destroyed right now and would take it along.
    function refocus() {
        Qt.callLater(view.focusNow);
    }

    function focusNow() {
        if (overlays.holdsKeys() || rename.path !== "")
            return;
        if (pick.save && !searching)
            frame.pickBar.nameField.forceActiveFocus();
        else if (searching)
            frame.content.search.focusField();
        else
            frame.content.forceActiveFocus();
    }

    // The mouse's side buttons walk the history anywhere over the view.
    // Nothing under them takes these buttons; open sheets and menus catch
    // all buttons first, and Quick Look keeps them to itself.
    TapHandler {
        acceptedButtons: Qt.BackButton | Qt.ForwardButton
        enabled: !overlays.quickLook.open
        onTapped: (eventPoint, button) => {
            if (button === Qt.BackButton)
                view.history.goBack();
            else
                view.history.goForward();
        }
    }

    DeskFrame {
        id: frame

        x: 10
        y: 6
        width: parent.width - 20
        height: parent.height - y - 10
        desk: view
    }

    // Fades with the frame, so an open sheet or Quick Look leaves with the
    // Desk instead of staying whole until the island clips it.
    DeskOverlays {
        id: overlays

        anchors.fill: parent
        opacity: frame.progress
        desk: view
    }
}
