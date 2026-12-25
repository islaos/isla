// The Queue page's Spotify part: the playing item and what Spotify plays next from the context.
.pragma library
.import "../rows/items.js" as Items
.import "../rows/layout.js" as Layout
.import "contexts.js" as Contexts
.import "join.js" as Join

function queueRows(body, contextName) {
    const rows = [];
    if (body.currently_playing) {
        const current = Items.itemRow(body.currently_playing, null);
        current.queueable = false;
        current.action = "Playing";
        rows.push(Layout.header("Playing now", "", "h:playing"), current);
    }
    const next = [];
    // No API jumps into the queue, so Enter skips forward i + 1 times.
    (body.queue || []).forEach((t, i) => {
        if (!t || !t.uri) return;
        const row = Items.itemRow(t, { skip: i + 1 });
        row.key = t.uri + "#" + i;
        row.action = "Skip to";
        next.push(row);
    });
    if (next.length > 0) rows.push(Layout.header("Next from " + contextName, "set by Spotify", "h:next"), ...next);
    return rows;
}

// arg { contextUri }: the playing context, named in the "Next from" header.
function loadQueue(env, arg, cb) {
    Join.parallel(
        [
            (done) => Join.get(env.api, { path: "/me/player/queue" }, done),
            (done) => Contexts.nameOf(env, arg && arg.contextUri, done),
        ],
        ([answer, name]) => {
            if (!answer.ok) return Join.fail(cb, answer.error);
            cb(Join.page(queueRows(answer.body, name), ""));
        }
    );
}
