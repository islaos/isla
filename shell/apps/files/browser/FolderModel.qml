// One folder's listing from the core, sorted folders first and reloaded in place on change.
import QtQuick
import qs.apps.files

// One folder's listing for the Desk: asks the core for `path` (an absolute
// directory, `recent:` or `trash:`), keeps the reply sorted by `sortKey` with
// folders first, and reloads in place when the core says the folder changed.
// Sorting is one O(n log n) pass over precomputed keys per reply or sort
// change, so big folders stay cheap.
QtObject {
    id: model

    property string path: ""
    property bool hidden: false
    // "name", "modified", "size" or "kind".
    property string sortKey: "name"
    property bool sortDesc: false
    // Entries for which this returns false stay out of `entries` (a file
    // pick's filter); null keeps all.
    property var filter: null

    property var entries: []
    property bool loading: false
    property string error: ""
    property real free: 0
    property real total: 0
    property bool writable: false
    // Bumped on every reply so views can tell a reload (keep scroll and
    // selection) from a new folder.
    property int revision: 0

    readonly property bool isTrash: path === "trash:"
    readonly property bool isRecent: path === "recent:"
    readonly property bool isVirtual: isTrash || isRecent

    // A reply for this request id is the one that counts; older ones are
    // dropped so fast navigation never shows a stale folder.
    property int pendingId: -1
    property var raw: []

    signal loaded(bool reload)

    function load(newPath) {
        const reload = newPath === path && revision > 0;
        if (!reload) {
            path = newPath;
            entries = [];
            raw = [];
            error = "";
        }
        loading = true;
        const id = Files.request("list", {
            "path": newPath,
            "hidden": hidden
        }, (ok, result) => {
            if (id !== model.pendingId)
                return;
            model.loading = false;
            if (!ok) {
                model.error = String(result);
                model.raw = [];
                model.entries = [];
            } else {
                model.error = "";
                model.raw = result.entries;
                model.free = result.free || 0;
                model.total = result.total || 0;
                model.writable = result.writable === true;
                model.resort();
            }
            model.revision++;
            model.loaded(reload);
        });
        pendingId = id;
    }

    function reload() {
        if (path !== "")
            load(path);
    }

    // Natural order: "file 2" before "file 10", case and accents aside.
    function chunks(name) {
        return name.toLowerCase().match(/(\d+|\D+)/g) || [""];
    }

    function natural(a, b) {
        const n = Math.min(a.length, b.length);
        for (let i = 0; i < n; i++) {
            const x = a[i];
            const y = b[i];
            if (x === y)
                continue;
            const dx = x.charCodeAt(0) >= 48 && x.charCodeAt(0) <= 57;
            const dy = y.charCodeAt(0) >= 48 && y.charCodeAt(0) <= 57;
            if (dx && dy) {
                const d = parseInt(x, 10) - parseInt(y, 10);
                if (d !== 0)
                    return d;
                continue;
            }
            return x.localeCompare(y);
        }
        return a.length - b.length;
    }

    function timeOf(entry) {
        if (isTrash)
            return entry.deleted || entry.mtime;
        if (isRecent)
            return entry.used || entry.mtime;
        return entry.mtime;
    }

    function resort() {
        const key = sortKey;
        const sign = sortDesc ? -1 : 1;
        const keep = filter;
        const rows = (keep ? raw.filter(keep) : raw).map(entry => ({
                    "entry": entry,
                    "name": chunks(entry.name),
                    "time": timeOf(entry),
                    "size": entry.dir ? entry.items : entry.size
                }));
        rows.sort((a, b) => {
            // Folders stay on top whatever the direction.
            if (a.entry.dir !== b.entry.dir)
                return a.entry.dir ? -1 : 1;
            let d = 0;
            if (key === "modified")
                d = a.time - b.time;
            else if (key === "size")
                d = a.size - b.size;
            else if (key === "kind")
                d = a.entry.kind.localeCompare(b.entry.kind);
            if (d === 0)
                d = natural(a.name, b.name);
            return d * sign;
        });
        const next = rows.map(row => row.entry);
        // A new array resets the views (delegates, an open rename field),
        // so a reload that changed nothing keeps the old one.
        if (!same(entries, next))
            entries = next;
    }

    function same(a, b) {
        if (a.length !== b.length)
            return false;
        for (let i = 0; i < a.length; i++) {
            const x = a[i];
            const y = b[i];
            if (x.path !== y.path || x.mtime !== y.mtime || x.size !== y.size || x.items !== y.items || x.thumb !== y.thumb)
                return false;
        }
        return true;
    }

    onSortKeyChanged: resort()
    onSortDescChanged: resort()
    onFilterChanged: resort()
    onHiddenChanged: reload()
}
