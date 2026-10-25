// The browser's place as plain data: the tab, filter, query, sorts and every page on the stack with its scroll and selection, and back.
.pragma library
.import "../nav/pages.js" as Pages

const SECTIONS = ["home", "playlists", "albums", "artists", "liked", "recent", "queue"];
const DRILLS = ["album", "playlist", "artist", "show"];
const MAX_DEPTH = 8;

// `stack` holds the browser's pages (PageStack), top last; the top one's
// scroll and keyboard selection are read from the list. Pages keep ids
// only, never titles or covers: the root is rebuilt from the tab, filter
// and query, a drill-in from its kind and id.
function snapshot(b, stack, sorts) {
    return {
        section: b.section,
        filter: b.filter,
        query: b.query,
        sorts: sorts,
        stack: stack.map((p, i) => ({
            kind: p.kind,
            id: i > 0 && p.arg && typeof p.arg.id === "string" ? p.arg.id : "",
            readable: i > 0 && p.arg && typeof p.arg.readable === "boolean" ? p.arg.readable : undefined,
            scrollY: Math.round(p.scrollY || 0),
            selected: p.lastSelected
        }))
    };
}

function isText(x) {
    return typeof x === "string";
}

function placeOf(s, spec) {
    return Object.assign(spec, {
        scrollY: typeof s.scrollY === "number" && s.scrollY > 0 ? s.scrollY : 0,
        selected: typeof s.selected === "number" ? s.selected : -1
    });
}

// The pages a saved place puts back, built again by the browser's own page
// rules (pages.js): the root from the tab, filter and query (the Queue on
// `contextUri`, what plays now), then each drill-in with a known kind and
// an id; anything else drops, with the pages above it. Null when there is
// no saved place.
function specsOf(place, contextUri) {
    if (!place || !Array.isArray(place.stack) || place.stack.length === 0)
        return null;
    const saved = place.stack.slice(0, MAX_DEPTH);
    const query = isText(place.query) ? place.query.trim() : "";
    const specs = [placeOf(saved[0] || {}, Pages.rootSpec(sectionOf(place), filterOf(place), query, contextUri))];
    for (const s of saved.slice(1)) {
        if (!s || DRILLS.indexOf(s.kind) < 0 || !isText(s.id) || s.id === "")
            break;
        const open = { id: s.id, uri: "spotify:" + s.kind + ":" + s.id };
        if (typeof s.readable === "boolean")
            open.readable = s.readable;
        const spec = Pages.drillSpec(s.kind, open);
        if (!spec)
            break;
        specs.push(placeOf(s, spec));
    }
    return specs;
}

function sectionOf(place) {
    return place && SECTIONS.indexOf(place.section) >= 0 ? place.section : "home";
}

function filterOf(place) {
    return place && Pages.FILTERS.indexOf(place.filter) >= 0 ? place.filter : "all";
}

// The saved sorts over the defaults, each one its list offers (`choices`;
// a list without choices keeps its default).
function sortsOf(place, defaults, choices) {
    const out = Object.assign({}, defaults);
    const saved = place && place.sorts ? place.sorts : {};
    for (const kind of Object.keys(choices)) {
        if (choices[kind].indexOf(saved[kind]) >= 0)
            out[kind] = saved[kind];
    }
    return out;
}
