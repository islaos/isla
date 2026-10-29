// Mail's triage: an op applied to the list and the open thread at once, sent to the helper, undone with its inverse and rolled back when it fails.
import QtQuick
import "acts.js" as Acts
import "texts.js" as Texts

// Optimistic: the rows change (or leave the listed box) before the helper
// answers; a failure puts the rows as they were back and toasts why. The
// toast's Undo restores the rows and sends the inverse op. Rows taken out
// stay `hidden` while their op is in flight, so a refresh landing then
// does not bring them back. Ops on another account than the listed one
// (a banner's) change nothing on screen.
QtObject {
    id: acts

    required property var core
    required property var store
    required property var list
    required property var reader
    required property var accounts

    property var hidden: ({})

    function act(op, ids, label) {
        run(store.account, op, ids, label, true);
    }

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

    // done(ok) runs after the helper answered, before the failure toast;
    // `extra` adds arguments (untrash's and notSpam's `inbox`).
    function send(account, op, ids, label, done, extra) {
        core.request("act", Object.assign({
            account: account,
            threads: ids,
            op: op,
            label: label
        }, extra || {}), (ok, r, message) => {
            hide(ids, false);
            if (account === store.account)
                store.sync(false);
            if (done(ok) !== false && !ok)
                store.toast(Acts.failed(op) + ": " + Texts.error(r, message), null);
        });
    }

    // `toast`: the done line with Undo (a banner's or the reader's own
    // read mark has none). `job` follows the act until the helper
    // answers, so an Undo pressed before then waits for it: the inverse
    // goes out only after the act landed, and an act that failed is
    // undone by putting the rows back alone.
    function run(account, op, ids, label, toast) {
        if (!Acts.known(op) || !ids || ids.length === 0)
            return;
        const here = account === store.account;
        const before = here ? snapshot(ids) : null;
        // Undoing a trash or spam from the Inbox puts the threads back
        // there; elsewhere the helper restores what it moved itself.
        const fromInbox = here && list.view.box === "inbox";
        const job = {
            done: false,
            ok: false,
            undone: false
        };
        if (here)
            applyLocal(op, ids, label);
        send(account, op, ids, label, ok => {
            job.done = true;
            job.ok = ok;
            if (!ok && here)
                restore(before);
            if (ok && job.undone)
                reverse(account, op, ids, label, fromInbox);
            return !job.undone;
        });
        if (toast)
            store.toast(Acts.done(op, ids.length), () => undo(job, account, op, ids, label, before, fromInbox));
    }

    function undo(job, account, op, ids, label, before, fromInbox) {
        if (job.undone)
            return;
        job.undone = true;
        if (before)
            restore(before);
        if (job.done && job.ok)
            reverse(account, op, ids, label, fromInbox);
    }

    // The inverse op; a failure brings the list back from the helper.
    function reverse(account, op, ids, label, fromInbox) {
        const back = Acts.inverse(op);
        const extra = fromInbox && (back === "untrash" || back === "notSpam") ? {
            inbox: true
        } : null;
        send(account, back, ids, label, ok => {
            if (!ok && account === store.account)
                store.sync(true);
        }, extra);
    }
}
