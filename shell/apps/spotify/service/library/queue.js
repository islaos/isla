// The Queue page's Spotify part: the playing item and what Spotify plays next from the context.
.pragma library
.import "../rows/items.js" as Items
.import "../rows/layout.js" as Layout
.import "../rows/words.js" as Words
.import "contexts.js" as Contexts
.import "join.js" as Join

function queueRows(body, contextName) {
    const rows = [];
    if (body.currently_playing) {
        const current = Items.itemRow(body.currently_playing, null);
        current.queueable = false;
        Words.set(current, "action", Words.phrase(Words.PLAYING));
        rows.push(Layout.header(Words.phrase(Words.PLAYING_NOW), "", "h:playing"), current);
    }
    const next = [];
    // No API jumps into the queue, so Enter skips forward i + 1 times.
    (body.queue || []).forEach((t, i) => {
        if (!t || !t.uri) return;
        const row = Items.itemRow(t, { skip: i + 1 });
        row.key = t.uri + "#" + i;
        Words.set(row, "action", Words.phrase(Words.SKIP_TO));
        next.push(row);
    });
    const title = Words.phrase(Words.NEXT_FROM, contextName);
    if (next.length > 0) rows.push(Layout.header(title, Words.phrase(Words.SET_BY_SPOTIFY), "h:next"), ...next);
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
