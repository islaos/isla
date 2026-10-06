// Browser page stack: pages as plain objects with their selection and scroll, a one-minute cache, loading through Spotify.
import QtQuick
import qs.apps.spotify

// The browser's pages, root first. Pages are plain JS objects mutated in
// place; bumping `revision` re-runs the bindings that read them (the page
// object itself never changes). A page keeps the row it had selected and
// its scroll offset, so going back lands where you left.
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
        return page !== null && page.loading && page.rows.length === 0;
    }
    readonly property string error: {
        revision;
        return page ? page.error : "";
    }
    readonly property int depth: stack.length

    readonly property var cacheable: ["home", "playlists", "liked", "playlist", "album", "artist", "show", "search"]

    // A page got its rows, from the cache or from Spotify, while still on
    // the stack. `first` says it had none before.
    signal loaded(var p, bool fromCache, bool first)

    // spec: { key, kind, arg, title, kindLabel }.
    function make(spec) {
        return {
            key: spec.key,
            kind: spec.kind,
            arg: spec.arg,
            title: spec.title || "",
            kindLabel: spec.kindLabel || "",
            rows: [],
            next: "",
            empty: false,
            loading: true,
            error: "",
            loadingMore: false,
            lastSelected: -1,
            scrollY: 0
        };
    }

    function touch() {
        revision++;
    }

    // Makes the page for `spec`, as the new root or on top, and loads it
    // (the queue and recent plays always fresh).
    function open(spec, asRoot) {
        const p = make(spec);
        stack = asRoot ? [p] : stack.concat([p]);
        load(p, p.kind === "queue" || p.kind === "recent");
        return p;
    }

    function pop() {
        stack = stack.slice(0, -1);
    }

    function take(p, res) {
        p.rows = res.rows || [];
        p.next = res.next || "";
        p.empty = res.empty === true;
        p.error = res.error || "";
        p.loading = false;
    }

    function load(p, force) {
        const hit = cache[p.key];
        const first = p.rows.length === 0;
        if (!force && cacheable.indexOf(p.kind) >= 0 && hit && Date.now() - hit.at < 60000) {
            take(p, hit.res);
            touch();
            loaded(p, true, first);
            return;
        }
        if (p.error !== "")
            p.rows = [];
        p.loading = true;
        p.error = "";
        touch();
        Spotify.load(p.kind, p.arg, res => {
            pages.take(p, res);
            if (!p.error && pages.cacheable.indexOf(p.kind) >= 0)
                pages.cache[p.key] = { res: res, at: Date.now() };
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
