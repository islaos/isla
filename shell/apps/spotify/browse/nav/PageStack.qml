// Browser page stack: pages with their selection, scroll and sort, filled page by page under placeholders, and a short cache.
import QtQuick
import qs.apps.spotify
import "paging.js" as Paging

// The browser's pages, root first. Pages are plain JS objects mutated in
// place; bumping `revision` re-runs the bindings that read them (the page
// object itself never changes). A page keeps the row it had selected and
// its scroll offset, so going back lands where you left.
//
// A paged list (Spotify's `paged` answer) holds a placeholder row for every
// item not loaded yet; ensure(from, to) fetches the pages of 50 under a
// range of rows. A list sorted by name ("A to Z") fetches every page first
// (`progress` counts the items in), then sorts; `natural` keeps Spotify's
// order to switch back at once.
QtObject {
    id: pages

    property var stack: []
    property int revision: 0
    property var cache: ({})
    // The sort of each list that has one: added (Recently added), order
    // (Spotify's own, "Your order") or name (A to Z). Artists are A to Z only.
    property var sorts: ({ liked: "added", playlists: "order", albums: "added", artists: "name" })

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

    readonly property var cacheable: ["home", "playlists", "albums", "artists", "liked", "playlist", "album", "artist", "show", "search"]
    // Sortable lists offer two sorts; artists only A to Z.
    readonly property var choices: ({ liked: ["added", "name"], albums: ["added", "name"], playlists: ["order", "name"] })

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
            empty: false,
            loading: true,
            error: "",
            missing: false,
            lastSelected: -1,
            scrollY: 0,
            sort: sorts[spec.kind] || "order",
            paged: false,
            prefix: 0,
            total: 0,
            fetched: ({}),
            pending: ({}),
            natural: null,
            progress: -1,
            gen: 0,
            run: 0,
            waiting: false,
            gap: 0,
            stale: false,
            restored: false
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

    // Puts saved pages back (a restored place): every page is made, only
    // the top one loads; the others load when you go back to them.
    function restore(specs) {
        // Pages under the top one are not loading until they show (pop()).
        stack = specs.map((s, i) => Object.assign(make(s), { scrollY: s.scrollY || 0, lastSelected: s.selected === undefined ? -1 : s.selected, loading: i === specs.length - 1, restored: true }));
        if (page)
            load(page, page.kind === "queue" || page.kind === "recent");
    }

    function pop() {
        stack = stack.slice(0, -1);
        if (page && page.stale)
            refreshStale();
        else if (page && page.waiting && page.sort === "name" && !Spotify.rateLimited)
            fill.arrange(page);
        else if (page && page.rows.length === 0 && !page.loading)
            load(page, false);
    }

    // Isla's own library writes (a like, a save, a playlist change) drop
    // the cached pages they change at once, so Liked shows a song just
    // liked. A list sorted A to Z gets the write patched in (one request);
    // the page on screen reloads; the pages under it reload when they show
    // again. Changes made elsewhere (the phone) wait out the cache.
    function forget(write) {
        for (const key of write.keys)
            delete cache[key];
        for (const p of stack) {
            if (write.keys.indexOf(p.key) < 0)
                continue;
            if (p.natural && p.progress < 0)
                fill.patch(p, write);
            else if (p === page && !p.loading)
                load(p, true);
            else
                p.stale = true;
        }
    }

    // Reloads the page on top if a write made it stale while it was hidden.
    function refreshStale() {
        if (!page || !page.stale)
            return;
        page.stale = false;
        load(page, true);
    }

    readonly property Connections _writes: Connections {
        target: Spotify

        function onLibraryWriteChanged() {
            pages.forget(Spotify.libraryWrite);
        }
    }

    function take(p, res) {
        p.gen++;
        p.run++;
        p.waiting = false;
        p.rows = res.rows || [];
        p.empty = res.empty === true;
        p.error = res.error || "";
        p.missing = res.missing === true;
        p.loading = false;
        p.paged = res.paged === true;
        p.prefix = res.prefix || 0;
        p.total = res.total || 0;
        p.fetched = p.paged ? { 0: true } : {};
        p.pending = {};
        p.natural = null;
        p.progress = -1;
        if (p.paged)
            p.rows = Paging.withBones(p.rows, p.prefix, p.total);
        if (p.sort === "name" && (p.paged || res.complete === true))
            fill.arrange(p);
    }

    function store(p) {
        if (p.error === "" && cacheable.indexOf(p.kind) >= 0)
            cache[p.key] = { page: Object.assign({}, p, { fetched: Object.assign({}, p.fetched), pending: {}, pendingPlace: false, stale: false }), at: Date.now() };
    }

    // Lists fetched whole (A to Z) stay ten minutes, the rest one.
    function fresh(hit) {
        return hit && Date.now() - hit.at < (hit.page.natural ? 600000 : 60000);
    }

    function load(p, force) {
        const hit = cache[p.key];
        const first = p.rows.length === 0;
        if (!force && fresh(hit) && hit.page.sort === p.sort) {
            Object.assign(p, hit.page, { lastSelected: p.lastSelected, scrollY: p.scrollY, pendingPlace: p.pendingPlace === true, fetched: Object.assign({}, hit.page.fetched), pending: {}, gen: p.gen + 1, run: p.run + 1 });
            // An A to Z run left part way carries on from what it had.
            if (p.sort === "name" && p.paged && !p.natural)
                fill.arrange(p);
            touch();
            loaded(p, true, first);
            return;
        }
        if (p.error !== "")
            p.rows = [];
        const gen = ++p.gen;
        p.run++;
        p.loading = true;
        p.error = "";
        touch();
        Spotify.load(p.kind, p.arg, res => {
            if (p.gen !== gen)
                return;
            pages.take(p, res);
            if (p.progress < 0)
                pages.store(p);
            if (pages.stack.indexOf(p) < 0)
                return;
            pages.touch();
            pages.loaded(p, false, first);
        });
    }

    // Fetches the pages under rows from..to of the page on top.
    function ensure(from, to) {
        fill.ensure(from, to);
    }

    readonly property PageFill fill: PageFill {
        pages: pages
    }

    // Sets the sort of `kind` (and of the page on top when it is that list).
    function setSort(kind, sort) {
        sorts = Object.assign({}, sorts, { [kind]: sort });
        const p = page;
        if (!p || p.kind !== kind || p.sort === sort)
            return;
        p.sort = sort;
        if (sort === "name" && !p.loading) {
            fill.arrange(p);
        } else if (p.natural) {
            p.rows = p.natural;
            p.natural = null;
        }
        p.progress = sort === "name" ? p.progress : -1;
        touch();
    }
}
