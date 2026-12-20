// Mail's optimistic row edits: the list and the open thread changed in place, snapshotted and put back, and the rows hidden while their op is in flight.
import QtQuick
import "acts.js" as Acts

// Used by MailActs: `list` is the MailList and `reader` the MailReader whose
// rows an op edits before the helper answers.
QtObject {
    id: root

    required property var list
    required property var reader

    property var hidden: ({})

    // What the list and the reader showed for `ids`, to put back.
    function snapshot(ids) {
        const rows = [];
        list.threads.forEach((t, i) => {
            if (ids.includes(t.id))
                rows.push({
                    index: i,
                    row: t
                });
        });
        const open = reader.thread && ids.includes(reader.thread.thread.id) ? reader.thread : null;
        return {
            view: list.view,
            rows: rows,
            open: open
        };
    }

    function hide(ids, on) {
        const next = Object.assign({}, hidden);
        for (const id of ids)
            if (on)
                next[id] = true;
            else
                delete next[id];
        hidden = next;
    }

    function applyLocal(op, ids, label) {
        if (Acts.removes(op, list.view.box, label)) {
            hide(ids, true);
            list.threads = list.threads.filter(t => !ids.includes(t.id));
        } else {
            list.threads = list.threads.map(t => ids.includes(t.id) ? Acts.applyRow(t, op, label) : t);
        }
        if (reader.thread && ids.includes(reader.thread.thread.id))
            reader.thread = Acts.applyOpen(reader.thread, op, label);
    }

    // Puts the snapshot's rows back where they were, if the same list
    // still shows, and the open thread as it was.
    function restore(before) {
        if (list.view === before.view) {
            let rows = list.threads.slice();
            for (const s of before.rows) {
                const at = rows.findIndex(t => t.id === s.row.id);
                if (at >= 0)
                    rows[at] = s.row;
                else
                    rows.splice(Math.min(s.index, rows.length), 0, s.row);
            }
            list.threads = rows;
        }
        if (before.open && reader.thread && reader.thread.thread.id === before.open.thread.id)
            reader.thread = before.open;
    }
}
