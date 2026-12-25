// Browser page records: a blank page for a spec, a page taking a load's result, and the cache entry rules.
.pragma library
.import "paging.js" as Paging

// spec: { key, kind, arg, title, kindLabel }.
function make(spec, sorts) {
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
        fetched: {},
        pending: {},
        natural: null,
        progress: -1,
        gen: 0,
        run: 0,
        waiting: false,
        gap: 0,
        stale: false,
        restored: false,
    };
}

// Puts a load's result on the page (the caller arranges an A to Z list).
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
    if (p.paged) p.rows = Paging.withBones(p.rows, p.prefix, p.total);
}

// The cache entry of a page: a copy with no loads in flight.
function entry(p) {
    return {
        page: Object.assign({}, p, {
            fetched: Object.assign({}, p.fetched),
            pending: {},
            pendingPlace: false,
            stale: false,
        }),
        at: Date.now(),
    };
}

// Lists fetched whole (A to Z) stay ten minutes, the rest one.
function fresh(hit) {
    return hit && Date.now() - hit.at < (hit.page.natural ? 600000 : 60000);
}
