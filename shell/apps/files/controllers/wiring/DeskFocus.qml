// Where the Desk's keyboard goes and what is up over the listing: the search, the scanner, focus hand-backs and Files requests.
import QtQuick
import qs.apps.files

QtObject {
    id: focus

    // The Desk (FilesView): its `deskFrame` and `overlays` too.
    required property var desk

    readonly property Connections requests: Connections {
        target: Files

        function onShowingChanged() {
            focus.takeRequests();
        }
    }

    // The Desk came up (`shown`): serve a request, else show the folder it left off at.
    function opened(shown) {
        if (!shown)
            return;
        Files.start();
        if (takeRequests())
            return;
        if (desk.folder.path === "")
            desk.history.navigate(desk.history.lastPath || Files.home);
        else
            desk.history.refresh();
        refocus();
    }

    function takeRequests() {
        if (!desk.shown)
            return false;
        if (desk.pick.picking && desk.pick.begin())
            return true;
        const request = Files.showing;
        if (!request || request.screen !== desk.outputName)
            return false;
        Files.showing = null;
        desk.history.show(request);
        refocus();
        return true;
    }

    function openSearch(text) {
        desk.scanning = false;
        desk.rename.path = "";
        desk.searching = true;
        desk.deskFrame.content.search.begin(text);
    }

    function closeSearch() {
        desk.searching = false;
        desk.deskFrame.content.search.stop();
        refocus();
    }

    function openScanner() {
        if (desk.pick.picking)
            return;
        desk.searching = false;
        desk.scanning = true;
    }

    // Names of the overlays that are up (for the dev harness).
    function openOverlays() {
        return (desk.searching ? ["search"] : []).concat(desk.scanning ? ["scan"] : [], desk.overlays.openNames());
    }

    function focusContent() {
        if (!desk.searching)
            desk.deskFrame.content.forceActiveFocus();
    }

    // Gives the keyboard back to the search field or the listing once an
    // overlay or inline editor is gone. Deferred: the item that had focus
    // is often being destroyed right now and would take it along.
    function refocus() {
        Qt.callLater(focus.focusNow);
    }

    function focusNow() {
        if (desk.overlays.holdsKeys() || desk.rename.path !== "")
            return;
        if (desk.pick.save && !desk.searching)
            desk.deskFrame.pickBar.nameField.forceActiveFocus();
        else if (desk.searching)
            desk.deskFrame.content.search.focusField();
        else
            desk.deskFrame.content.forceActiveFocus();
    }
}
