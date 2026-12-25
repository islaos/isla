// Browser selection: the highlighted row, moving it by key, and acting on the picked row.
import QtQuick
import qs.apps.spotify.browse
import qs.apps.spotify
import "../selection.js" as Selection
import "../row-actions.js" as RowActions

QtObject {
    id: pick

    required property Browser owner

    function select(i, keyboard) {
        owner.selected = i;
        owner.byKeyboard = keyboard;
        if (keyboard)
            owner.results.ensureVisible(i);
    }

    function move(delta) {
        const results = owner.results;
        // A selection scrolled out of view is left behind: the keys start
        // from the rows on screen.
        const kept = owner.selected >= 0 && owner.selected >= results.first && owner.selected <= results.last;
        const i = Selection.step(owner.rows, kept ? owner.selected : results.edgeRow(delta > 0), delta);
        if (i >= 0)
            select(i, true);
    }

    // Home and End: the first or the last row of the list.
    function jump(toEnd) {
        move(toEnd ? owner.rows.length : -owner.rows.length);
        if (!toEnd)
            owner.results.scrollTo(0);
    }

    function open(index) {
        const row = owner.rows[index];
        return row && row.open ? owner.openPage(row.open.kind, row.open) : false;
    }

    // The rows changed: follow Isla's queue reorder, or drop a selection past the end.
    function rowsMoved() {
        const rows = owner.rows;
        const i = owner.pendingQueued >= 0 ? rows.findIndex(r => r.inQueue === owner.pendingQueued) : -1;
        owner.pendingQueued = -1;
        if (i >= 0)
            select(i, true);
        else if (owner.selected >= rows.length)
            owner.selected = -1;
    }

    function activate(index) {
        return RowActions.activate(owner, Spotify, index);
    }
    function pickCard(card) {
        RowActions.pickCard(owner, Spotify, card);
    }
    function queueSelected() {
        RowActions.queueSelected(owner, Spotify);
    }
    function moveQueued(delta) {
        return RowActions.moveQueued(owner, Spotify, delta);
    }
    function removeSelected() {
        owner.results.queue.removeAt(owner.selected);
    }
}
