// The Desk's selection by path (so a reload keeps it), its keyboard cursor and the Shift anchor.
import QtQuick
import qs.apps.files.browser

// Selection by path, so a reload keeps it; `current` is the keyboard
// cursor (an index into folder.entries) and `anchor` where a Shift range
// starts.
QtObject {
    id: root

    required property FolderModel folder
    // A pick of one thing: the selection keeps only the newest path.
    property bool single: false

    property var paths: ({})
    property int count: 0
    property int current: -1
    property int anchor: -1
    property string currentPath: ""

    function set(map) {
        if (single) {
            const keys = Object.keys(map);
            if (keys.length > 1) {
                map = {};
                map[keys[keys.length - 1]] = true;
            }
        }
        paths = map;
        count = Object.keys(map).length;
    }

    // Nothing selected and no cursor, for a folder about to load.
    function reset() {
        paths = {};
        count = 0;
        current = -1;
        anchor = -1;
        currentPath = "";
    }

    function isSelected(i) {
        const e = folder.entries[i];
        return e !== undefined && paths[e.path] === true;
    }

    function setCurrent(i) {
        current = i;
        currentPath = i >= 0 && i < folder.entries.length ? folder.entries[i].path : "";
    }

    function selectOnly(i) {
        const e = folder.entries[i];
        if (!e)
            return;
        const next = {};
        next[e.path] = true;
        set(next);
        setCurrent(i);
        anchor = i;
    }

    function toggle(i) {
        const e = folder.entries[i];
        if (!e)
            return;
        const next = Object.assign({}, paths);
        if (next[e.path])
            delete next[e.path];
        else
            next[e.path] = true;
        set(next);
        setCurrent(i);
        anchor = i;
    }

    function selectRange(i) {
        const from = anchor >= 0 ? anchor : (current >= 0 ? current : i);
        const next = {};
        const entries = folder.entries;
        for (let k = Math.min(from, i); k <= Math.max(from, i); k++)
            next[entries[k].path] = true;
        set(next);
        setCurrent(i);
        anchor = from;
    }

    function selectAll() {
        if (single)
            return;
        const next = {};
        for (const e of folder.entries)
            next[e.path] = true;
        set(next);
    }

    function clear() {
        set({});
    }

    function entries() {
        return folder.entries.filter(e => paths[e.path] === true);
    }

    function selectedPaths() {
        return entries().map(e => e.path);
    }

    // Moves the cursor by `delta` entries, selecting the entry it lands
    // on, or extending the range from the anchor with Shift.
    function moveCursor(delta, extend) {
        const n = folder.entries.length;
        if (n === 0)
            return;
        const from = current < 0 ? (delta > 0 ? -1 : n) : current;
        const to = Math.max(0, Math.min(n - 1, from + delta));
        if (extend) {
            if (anchor < 0)
                anchor = current < 0 ? to : current;
            const keep = anchor;
            selectRange(to);
            anchor = keep;
        } else {
            selectOnly(to);
        }
    }

    // Selects those of `wanted` the listing has (`index`: path to entry
    // index) with the cursor on the first; false when none is there yet.
    function selectListed(wanted, index) {
        const next = {};
        let first = -1;
        for (const p of wanted)
            if (index[p] !== undefined) {
                next[p] = true;
                if (first < 0 || index[p] < first)
                    first = index[p];
            }
        if (first < 0)
            return false;
        set(next);
        current = first;
        anchor = first;
        currentPath = folder.entries[first].path;
        return true;
    }

    // After a reload: keeps what is still listed and the cursor on the
    // same path, else as close to where it was as the listing allows.
    function keepListed(index) {
        const next = {};
        for (const p in paths)
            if (index[p] !== undefined)
                next[p] = true;
        set(next);
        current = currentPath !== "" && index[currentPath] !== undefined ? index[currentPath] : Math.min(current, folder.entries.length - 1);
    }

    // What the listing no longer shows (a pick filter changed) leaves the
    // selection.
    function dropHidden() {
        const kept = {};
        for (const e of folder.entries)
            if (paths[e.path])
                kept[e.path] = true;
        set(kept);
        setCurrent(folder.entries.findIndex(e => e.path === currentPath));
    }
}
