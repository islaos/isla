// The picker tray's state and actions: places, folder listing, the type filter, picks and the answer.
import QtQuick
import qs.apps.files
import qs.apps.files.quicklook
import "tray-logic.js" as Logic

// The host's request sets `request` and `multiple`; the tray answers it
// from `answered(paths)`, an array of plain paths in pick order or null for
// a cancel.
QtObject {
    id: ctrl

    property var request: null
    property bool multiple: true
    // The tray's Quick Look, hidden on a new request and on a cancel.
    required property QuickLook look

    // The chip the strip shows ("shelf", "recent:" or a folder) and the
    // folders entered from it.
    property string place: ""
    property var stack: []
    readonly property string folder: stack.length > 0 ? stack[stack.length - 1] : place
    property var raw: []
    property bool loading: false
    property string error: ""
    // Off: only files the page takes (and folders); on: everything.
    property bool showAll: false
    // Picked entries, in pick order.
    property var selected: []
    property int cursor: 0

    // The request's accepted types, kept after it is answered so the strip
    // does not change while the tray tucks away.
    property var types: []
    readonly property bool filtering: types.length > 0 && !showAll
    readonly property var shelfMatches: Files.shelf.filter(e => !e.dir && Logic.matches(ctrl.types, e))
    readonly property var entries: {
        const list = raw.filter(e => e.dir || !ctrl.filtering || Logic.matches(ctrl.types, e));
        return folder === "shelf" ? Logic.filesFirst(list) : list;
    }
    readonly property var chips: Logic.chips(shelfMatches.length > 0, Files.places)
    readonly property string typesLabel: Logic.typesLabel(types)
    // Files newest first (recents by last use), folders after them.
    readonly property var newest: ({
            "key": "newest",
            "folders": "last"
        })

    // The shelf changes under the picker (a file added from the Desk).
    readonly property Connections shelfWatch: Connections {
        target: Files

        function onShelfChanged() {
            if (ctrl.folder === "shelf")
                ctrl.raw = Files.shelf;
        }
    }

    signal answered(var paths)
    // The strip should bring `at` into view.
    signal scrollRequested(int at)

    function matches(entry) {
        return Logic.matches(types, entry);
    }

    function orderOf(path) {
        return Logic.orderOf(selected, path);
    }

    // A new request: fresh picks, the filter on, and the first place with
    // something to take: the shelf, else recent files, else Pictures.
    function begin() {
        look.hide();
        types = Logic.acceptedTypes(request);
        selected = [];
        showAll = false;
        stack = [];
        cursor = 0;
        error = "";
        if (shelfMatches.length > 0) {
            go("shelf");
            return;
        }
        place = "recent:";
        raw = [];
        loading = true;
        const asked = request;
        Files.request("recents", {
            "limit": 200,
            "sort": ctrl.newest
        }, (ok, result) => {
            if (ctrl.request !== asked || ctrl.folder !== "recent:")
                return;
            ctrl.loading = false;
            if (ok && result.entries.some(e => !e.dir && ctrl.matches(e))) {
                ctrl.raw = result.entries;
                return;
            }
            const pictures = Files.places.find(p => p.icon === "pictures" && p.path !== "");
            ctrl.go(pictures ? pictures.path : Files.home);
        });
    }

    function go(key) {
        place = key;
        stack = [];
        load();
    }

    function enter(entry) {
        stack = stack.concat([entry.path]);
        load();
    }

    function back() {
        if (stack.length === 0)
            return false;
        const left = folder;
        stack = stack.slice(0, -1);
        load(left);
        return true;
    }

    // Lists `folder`; `focusPath` puts the cursor back on the folder just
    // left.
    function load(focusPath) {
        const target = folder;
        cursor = 0;
        error = "";
        if (target === "shelf") {
            raw = Files.shelf;
            loading = false;
            return;
        }
        raw = [];
        loading = true;
        const done = (ok, result) => {
            if (ctrl.folder !== target)
                return;
            ctrl.loading = false;
            ctrl.raw = ok ? result.entries : [];
            ctrl.error = ok ? "" : String(result);
            if (focusPath)
                ctrl.cursor = Math.max(0, ctrl.entries.findIndex(e => e.path === focusPath));
            ctrl.scrollRequested(ctrl.cursor);
        };
        if (target === "recent:")
            Files.request("recents", {
                "limit": 200,
                "sort": newest
            }, done);
        else
            Files.request("list", {
                "path": target,
                "hidden": false,
                "sort": newest
            }, done);
    }

    function toggle(entry) {
        if (!entry || entry.dir)
            return;
        const at = orderOf(entry.path);
        if (at > 0)
            selected = selected.filter(e => e.path !== entry.path);
        else
            selected = multiple ? selected.concat([entry]) : [entry];
    }

    function moveTo(at) {
        if (entries.length === 0)
            return;
        cursor = Math.max(0, Math.min(entries.length - 1, at));
        scrollRequested(cursor);
    }

    function preview(at) {
        if (entries.length === 0)
            return;
        moveTo(at);
        look.show(entries, cursor);
    }

    // A click on the tile `entry` at `at`: the middle button previews,
    // else a folder opens and a file toggles.
    function click(entry, at, middle) {
        cursor = at;
        if (middle)
            preview(at);
        else if (entry.dir)
            enter(entry);
        else
            toggle(entry);
    }

    function nextPlace(step) {
        if (chips.length === 0)
            return;
        const at = chips.findIndex(c => c.key === place);
        go(chips[(at + step + chips.length) % chips.length].key);
    }

    // Enter: the picks; with none, the file under the cursor, or into the
    // folder under it.
    function attach() {
        if (selected.length > 0) {
            answered(selected.map(e => e.path));
            return;
        }
        const entry = entries[cursor];
        if (!entry)
            return;
        if (entry.dir)
            enter(entry);
        else
            answered([entry.path]);
    }

    function cancel() {
        look.hide();
        answered(null);
    }

    onRequestChanged: {
        if (request !== null)
            begin();
    }
    onEntriesChanged: {
        if (cursor >= entries.length)
            cursor = Math.max(0, entries.length - 1);
    }
}
