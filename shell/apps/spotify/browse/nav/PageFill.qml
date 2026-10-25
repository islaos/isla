// Fills a paged list: the pages of 50 under placeholders, the whole list for A to Z (one run per list), a like patched in, all held through Spotify's 429 backoff.
import QtQuick
import qs.apps.spotify
import "paging.js" as Paging

// Every fetch belongs to the page's generation (`gen`, bumped when the page
// loads again): an answer for an older one is dropped, so a reload never
// mixes with fetches still in flight. An A to Z run has its own token
// (`run`): it stops when the page leaves the stack (kept in the cache, so
// coming back carries on from what it had), when the sort changes, on a
// failed page and while Spotify asks to back off (429); `rateLimited`
// turning false resumes the list in view and the run.
QtObject {
    id: fill

    required property QtObject pages
    // The rows last in view (ensure()), resumed after a backoff.
    property int _from: 0
    property int _to: -1
    // The lists a like already reloaded in full this session (by page key).
    property var _reloaded: ({})

    // Fetches the pages under rows from..to of the page on top.
    function ensure(from, to) {
        _from = from;
        _to = to;
        const p = pages.page;
        if (!p || !p.paged || p.progress >= 0 || Spotify.rateLimited)
            return;
        for (const off of Paging.missingOffsets(p, from, to))
            fetchAt(p, off, null);
    }

    function fetchAt(p, off, then) {
        const gen = p.gen;
        p.pending[off] = true;
        Spotify.loadAt(p.kind, p.arg, off, res => {
            if (p.gen !== gen)
                return;
            delete p.pending[off];
            if (!res.error) {
                p.fetched[off] = true;
                p.rows = Paging.placePage(p.rows, p.prefix, off, res.rows);
            }
            if (then)
                then(!res.error);
            else
                fill.pages.store(p);
            fill.pages.touch(p);
        });
    }

    // A to Z: fetch what is missing (two pages at a time), then sort.
    function arrange(p) {
        if (!p.paged || Paging.nextOffset(p, 0) < 0 && Object.keys(p.pending).length === 0) {
            sortNow(p);
            return;
        }
        const run = ++p.run;
        p.waiting = false;
        p.progress = Paging.fetchedCount(p);
        const step = ok => {
            if (p.run !== run || p.sort !== "name")
                return;
            if (pages.stack.indexOf(p) < 0)
                return stop(p, "left");
            if (Spotify.rateLimited)
                return stop(p, "wait");
            if (!ok)
                return stop(p, "failed");
            p.progress = Paging.fetchedCount(p);
            const off = Paging.nextOffset(p, 0);
            if (off >= 0)
                fetchAt(p, off, step);
            else if (Object.keys(p.pending).length === 0)
                finish(p);
        };
        if (Spotify.rateLimited)
            return stop(p, "wait");
        for (let i = 0; i < 2; i++) {
            const off = Paging.nextOffset(p, 0);
            if (off >= 0)
                fetchAt(p, off, step);
        }
    }

    function sortNow(p) {
        p.natural = p.rows;
        // Items Spotify counts but never sent (unavailable songs), which a
        // patch's count must allow for.
        p.gap = p.total - Paging.itemCount(p.rows, p.prefix);
        p.rows = Paging.byName(p.rows, p.prefix);
        p.progress = -1;
        p.waiting = false;
    }

    // A run ends: "left" keeps what it fetched in the cache, "wait" resumes
    // after the backoff, "failed" puts the list back in its own order.
    function stop(p, why) {
        p.run++;
        if (why === "wait") {
            p.waiting = true;
        } else if (why === "left") {
            pages.store(p);
        } else {
            p.progress = -1;
            p.sort = pages.choices[p.kind][0];
            pages.setSort(p.kind, p.sort);
            Spotify.say("Couldn\u2019t load the whole list to sort it", "error", "alert", 4000);
        }
        pages.touch(p);
    }

    function finish(p) {
        sortNow(p);
        pages.store(p);
        pages.touch(p);
        if (pages.stack.indexOf(p) >= 0)
            pages.loaded(p, false, false);
    }

    // A like or a save from Isla on a list sorted A to Z: the newest 50 come
    // again and the write's songs join or leave. The count must match
    // Spotify's total less the items it never sends (`gap`); one that still
    // disagrees reloads the whole list, at most once per list a session,
    // after which the new gap is taken as it is.
    function patch(p, write) {
        const gen = p.gen;
        Spotify.loadAt(p.kind, p.arg, 0, res => {
            if (p.gen !== gen || !p.natural)
                return;
            const next = res.error ? null : Paging.merged(p.natural, p.prefix, res.rows, write);
            const items = next ? next.length - p.prefix : -1;
            if (!next || items !== res.total - (p.gap || 0) && !fill._reloaded[p.key]) {
                fill._reloaded[p.key] = true;
                return fill.pages.load(p, true);
            }
            p.total = res.total;
            p.gap = res.total - items;
            p.natural = Paging.recounted(next, p.prefix, res.total);
            p.rows = Paging.byName(p.natural, p.prefix);
            fill.pages.store(p);
            fill.pages.touch(p);
        });
    }

    // The backoff ended: every A to Z run waiting on the stack resumes,
    // and the list in view fills.
    function resume() {
        for (const p of pages.stack.slice()) {
            if (p.waiting && p.sort === "name")
                arrange(p);
        }
        ensure(_from, _to);
    }

    readonly property Connections _backoff: Connections {
        target: Spotify

        function onRateLimitedChanged() {
            if (!Spotify.rateLimited)
                fill.resume();
        }
    }
}
