// What the browser's rows do: Enter plays or opens a row, a Home card opens or plays, Shift Enter queues, and Isla's queued rows move.
.pragma library

// `b` is the Browser, `spotify` the Spotify singleton (a library script
// cannot see QML singletons).

// Enter: play the row (Isla's queued rows play now and leave the list),
// open it when it has nothing to play, or retry a failed page. A row not
// loaded yet does nothing.
function activate(b, spotify, index) {
    if (b.page && b.page.error !== "") {
        b.retry();
        return false;
    }
    const at = index === undefined ? b.selected : index;
    const row = b.rows[at];
    if (!row || row.kind === "bone")
        return false;
    if (row.inQueue !== undefined) {
        spotify.play({ uris: [row.uri] });
        spotify.queueRemove(row.inQueue);
    } else if (!spotify.activate(row)) {
        return b.open(at);
    }
    b.played();
    return true;
}

// A Home card: open its page, or play it (Liked Songs).
function pickCard(b, spotify, card) {
    if (card.open)
        b.openPage(card.open.kind, card.open);
    else if (spotify.activate(card))
        b.played();
}

// Shift Enter: the selected song joins Isla's queue (the count chip shows
// it during a search).
function queueSelected(b, spotify) {
    const row = b.selectedRow;
    if (!row || !row.queueable)
        return;
    if (b.query !== "")
        b.flashQueueCount();
    spotify.addToQueue(row);
    b.list.flashRow(b.selected);
}

// Alt Up/Down: moves the selected queued row; the selection follows it
// once the rows do (pendingQueued).
function moveQueued(b, spotify, delta) {
    const row = b.selectedRow;
    if (!row || row.inQueue === undefined)
        return false;
    b.pendingQueued = Math.max(0, Math.min(spotify.queuedByYou.length - 1, row.inQueue + delta));
    if (b.pendingQueued !== row.inQueue)
        spotify.queueMove(row.inQueue, delta);
    return true;
}
