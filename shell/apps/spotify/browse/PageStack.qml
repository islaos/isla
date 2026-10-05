// Browser page stack: pages as plain objects, a one-minute cache, and loading through Spotify.
import QtQuick
import qs.apps.spotify

// The browser's pages, root first. Pages are plain JS objects mutated in
// place; bumping `revision` re-runs the bindings that read them (the page
// object itself never changes).
QtObject {
    id: pages

    property var stack: []
    property int revision: 0
    property var cache: ({})

    readonly property var page: stack.length > 0 ? stack[stack.length - 1] : null
    readonly property var rows: {
        revision;
        return page ? page.rows : [];
    }
    readonly property bool loading: {
        revision;
        return page !== null && page.loading;
    }
    readonly property string error: {
        revision;
        return page ? page.error : "";
    }
    readonly property int depth: stack.length

    // A page got its rows, from the cache or from Spotify, while still on
    // the stack. `first` says it had none before.
    signal loaded(var p, bool fromCache, bool first)

    function make(spec, title) {
        return { key: spec.key, kind: spec.kind, arg: spec.arg, title: title || "", rows: [], next: "", loading: true, error: "", loadingMore: false, lastSelected: -1 };
    }

    function touch() {
        revision++;
    }

    function replace(p) {
        stack = [p];
    }

    function push(p) {
        stack = stack.concat([p]);
    }

    function pop() {
        stack = stack.slice(0, -1);
    }

    function load(p, force) {
        const cacheable = ["playlists", "liked", "playlist", "album", "artist", "search"].indexOf(p.kind) >= 0;
        const hit = cache[p.key];
        const first = p.rows.length === 0;
        if (!force && cacheable && hit && Date.now() - hit.at < 60000) {
            p.rows = hit.rows;
            p.next = hit.next;
            p.loading = false;
            touch();
            loaded(p, true, first);
            return;
        }
        p.loading = true;
        p.error = "";
        touch();
        Spotify.load(p.kind, p.arg, res => {
            p.rows = res.rows;
            p.next = res.next;
            p.error = res.error;
            p.loading = false;
            if (!res.error && cacheable)
                pages.cache[p.key] = { rows: res.rows, next: res.next, at: Date.now() };
            if (pages.stack.indexOf(p) < 0)
                return;
            pages.touch();
            pages.loaded(p, false, first);
        });
    }

    function loadMore() {
        const p = page;
        if (!p || !p.next || p.loadingMore)
            return;
        p.loadingMore = true;
        Spotify.loadMore(p.kind, p.arg, p.next, res => {
            p.loadingMore = false;
            if (res.error)
                return;
            p.rows = p.rows.concat(res.rows);
            p.next = res.next;
            delete pages.cache[p.key];
            pages.touch();
        });
    }
}
