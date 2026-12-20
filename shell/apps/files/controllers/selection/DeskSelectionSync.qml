// Reconciles the Desk's selection with a new listing: pending picks, reloads and filter changes.
import QtQuick

// `selection` is the DeskSelection these act on.
QtObject {
    id: root

    required property var selection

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
        selection.set(next);
        selection.current = first;
        selection.anchor = first;
        selection.currentPath = selection.folder.entries[first].path;
        return true;
    }

    // After a reload: keeps what is still listed and the cursor on the
    // same path, else as close to where it was as the listing allows.
    function keepListed(index) {
        const next = {};
        for (const p in selection.paths)
            if (index[p] !== undefined)
                next[p] = true;
        selection.set(next);
        selection.current = selection.currentPath !== "" && index[selection.currentPath] !== undefined ? index[selection.currentPath] : Math.min(selection.current, selection.folder.entries.length - 1);
    }

    // What the listing no longer shows (a pick filter changed) leaves the
    // selection.
    function dropHidden() {
        const kept = {};
        for (const e of selection.folder.entries)
            if (selection.paths[e.path])
                kept[e.path] = true;
        selection.set(kept);
        selection.setCurrent(selection.folder.entries.findIndex(e => e.path === selection.currentPath));
    }
}
