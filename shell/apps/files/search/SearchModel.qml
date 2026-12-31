// Find's state and logic: query, scope, streamed hits, recents, path completion, selection and actions.
import QtQuick
import qs.apps.files
import qs.services.state
import "logic/search-actions.js" as SearchActions
import "logic/search-requests.js" as SearchRequests
import "search-rows.js" as SearchRows
import "search-text.js" as SearchText

// An empty query lists recent files; typing searches names (and, with
// content on, contents) from the current folder or the whole home,
// streaming hits through Files. A query starting with / or ~ is a path the
// core completes.
QtObject {
    id: finder

    required property var desk
    // The query field's live text; run() takes the query from it.
    property string fieldText: ""

    property string query: ""
    // "folder" searches from the folder on the desk, "home" from home.
    property string scope: "folder"
    property bool content: false
    property int search: 0
    property bool done: true
    property var hits: []
    property var recents: []
    property var completions: []
    property string completionDir: ""
    property int selected: 0
    // Set by Up/Down: the keyboard is in the list rather than the query.
    property bool inList: false

    readonly property bool pathMode: query.startsWith("/") || query.startsWith("~")
    readonly property bool blank: query.trim() === ""
    readonly property string root: scope === "home" || desk.folder.isVirtual || desk.folder.path === "" ? Files.home : desk.folder.path
    readonly property string scopeName: root === Files.home ? qsTrId("files.searchModel.home") : Files.baseName(root)

    // Hits in display order and the rows that show them (with group
    // headers); both rebuilt per batch, a few hundred at most.
    readonly property var ordered: pathMode ? completions : (blank ? recents : SearchRows.order(hits))
    readonly property string header: {
        if (pathMode)
            return completions.length ? qsTrId("files.searchModel.in").arg(Files.tilde(completionDir)) : "";
        return blank && recents.length ? qsTrId("files.searchModel.recent") : "";
    }
    readonly property var rows: SearchRows.build(ordered, header, !pathMode && !blank)
    readonly property var current: ordered.length ? ordered[Math.min(selected, ordered.length - 1)] : null

    readonly property Timer debounce: Timer {
        interval: 120
        onTriggered: finder.run()
    }

    readonly property Connections results: Connections {
        target: Files

        function onSearchResults(search, hits, done) {
            if (search !== finder.search)
                return;
            finder.hits = finder.hits.concat(hits);
            finder.done = done;
        }
    }

    function stop() {
        SearchRequests.stop(finder, Files);
    }

    function run() {
        query = fieldText;
        selected = 0;
        inList = false;
        stop();
        if (pathMode)
            complete();
        else if (blank)
            loadRecents();
        else
            startSearch();
    }

    function complete() {
        SearchRequests.complete(finder, Files);
    }

    function loadRecents() {
        SearchRequests.loadRecents(finder, Files);
    }

    function startSearch() {
        SearchRequests.startSearch(finder, Files, IslaState.filesHidden);
    }

    // The user typed in the field: leave the list and search shortly.
    function typed() {
        inList = false;
        debounce.restart();
    }

    // Moves the selection by delta and returns its row, or -1 if empty.
    function move(delta) {
        if (ordered.length === 0)
            return -1;
        selected = Math.max(0, Math.min(ordered.length - 1, selected + delta));
        inList = true;
        return rows.findIndex(row => row.n === selected);
    }

    function pick(n) {
        selected = n;
        inList = true;
    }

    // Flips the "scope" chip between folder and home, or the "content" chip.
    function toggleChip(id) {
        if (id === "content")
            content = !content;
        else
            scope = scope === "home" ? "folder" : "home";
    }

    function activate(hit, reveal) {
        SearchActions.activate(finder.desk, hit, reveal);
    }

    // Enter: a typed path goes there, otherwise the selected hit opens.
    function accept(reveal) {
        SearchActions.accept(finder, Files, reveal);
    }

    function copyPath() {
        Files.request("copyText", {
            "text": current.path
        });
        desk.toast(qsTrId("files.searchModel.copiedThePath"));
    }

    // Quick Look over the file hits, starting at the selected one.
    function quickLookFiles() {
        const files = ordered.filter(h => !h.dir);
        desk.quickLookEntries(files, files.indexOf(current));
    }

    // Parent folder relative to home, "Documents / Lease".
    function place(hit) {
        return SearchText.place(Files.tilde(hit.parent));
    }

    onContentChanged: run()
    onRootChanged: if (!pathMode && !blank)
        run()
}
