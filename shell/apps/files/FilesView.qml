// Isla Files, the Desk: the file manager activity that wires the Desk's controllers to its frame and overlays.
import QtQuick
import Quickshell
import qs.apps.files.controllers.wiring
import qs.apps.files.desk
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
    // The last input on the listing was a key: the focus ring shows, a click hides it.
    property bool keyed: false
    readonly property Item dragProxy: overlays.dragProxy
    // The sheets and menus over the Desk (the Google Drive sheets open
    // through it).
    readonly property alias overlays: overlays
    readonly property alias deskFrame: frame

    readonly property alias folder: core.folder
    readonly property alias selection: core.selection
    readonly property alias history: core.history
    readonly property alias rename: core.rename
    readonly property alias ops: core.ops
    readonly property alias opener: input.opener
    readonly property alias dnd: input.dnd
    readonly property alias pick: input.pick
    readonly property alias shortcuts: input.shortcuts
    readonly property alias menus: input.menus

    DeskCore {
        id: core

        desk: view
    }
    DeskFocus {
        id: deskFocus

        desk: view
    }
    DeskInput {
        id: input

        desk: view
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

    onShownChanged: deskFocus.opened(shown)

    function takeRequests() {
        return deskFocus.takeRequests();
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
        deskFocus.openSearch(text);
    }

    function closeSearch() {
        deskFocus.closeSearch();
    }

    function openScanner() {
        deskFocus.openScanner();
    }

    function openOverlays() {
        return deskFocus.openOverlays();
    }

    function focusContent() {
        deskFocus.focusContent();
    }

    function refocus() {
        deskFocus.refocus();
    }

    SideButtons {
        desk: view
        enabled: !overlays.quickLook.open
    }

    DeskFrame {
        id: frame

        // The mock's frame: inset 12 all round (files.spec.json).
        x: 12
        y: 12
        width: parent.width - 24
        height: parent.height - 24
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
