// Focus's config rules: the defaults, a loaded config made sane, sites and app classes checked, time off dates, and each edit as a new config, with what counts as narrowing.
.pragma library

// The same rules as modules/focus/focus-state.jq, which root applies:
// a site is a bare lowercase domain, an app a Hyprland class, the
// schedule ISO weekdays (1 is Monday) and "HH:MM" with start before end.
const maxSites = 200;
const maxApps = 100;
const domainRe = /^(?=.{1,253}$)([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z][a-z0-9-]{0,61}[a-z0-9]$/;
const classRe = /^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$/;
const timeRe = /^([01][0-9]|2[0-3]):[0-5][0-9]$/;
const dateRe = /^[0-9]{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$/;

function defaults() {
    return {
        version: 1,
        schedule: { days: [1, 2, 3, 4, 5], start: "09:00", end: "18:00" },
        sites: ["x.com", "twitter.com", "reddit.com"],
        apps: [],
        offUntil: ""
    };
}

// A local Date as "YYYY-MM-DD", the form `offUntil` keeps.
function isoDate(d) {
    const pad = n => String(n).padStart(2, "0");
    return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate());
}

// "YYYY-MM-DD" as a local Date at noon (DST-safe for day steps), or null.
function parseDate(iso) {
    if (!dateRe.test(String(iso)))
        return null;
    const d = new Date(+iso.slice(0, 4), +iso.slice(5, 7) - 1, +iso.slice(8, 10), 12);
    return isoDate(d) === iso ? d : null;
}

function today() {
    return isoDate(new Date());
}

// `iso` moved `days` days, or "" when it is not a date.
function shiftDate(iso, days) {
    const d = parseDate(iso);
    if (d === null)
        return "";
    d.setDate(d.getDate() + days);
    return isoDate(d);
}

// A typed day as "YYYY-MM-DD": that form, or "DD/MM" or "DD/MM/YYYY"
// (a "DD/MM" already past this year is next year's); "" otherwise.
function typedDate(text) {
    const t = String(text ?? "").trim();
    if (parseDate(t) !== null)
        return t;
    const m = /^([0-9]{1,2})\/([0-9]{1,2})(?:\/([0-9]{4}))?$/.exec(t);
    if (!m)
        return "";
    const pad = n => String(n).padStart(2, "0");
    let iso = (m[3] ?? new Date().getFullYear()) + "-" + pad(m[2]) + "-" + pad(m[1]);
    if (parseDate(iso) === null)
        return "";
    if (!m[3] && iso < today())
        iso = String(+iso.slice(0, 4) + 1) + iso.slice(4);
    return parseDate(iso) !== null ? iso : "";
}

// A typed site as its bare domain ("https://www.reddit.com/r/x" is
// "reddit.com"), or "" when it is not one.
function domain(text) {
    let d = String(text ?? "").trim().toLowerCase();
    d = d.replace(/^[a-z][a-z0-9+.-]*:\/\//, "").replace(/[/?#].*$/, "").replace(/:[0-9]*$/, "").replace(/\.$/, "");
    d = d.replace(/^www\./, "");
    return domainRe.test(d) ? d : "";
}

// A typed window class, trimmed, or "" when Hyprland could not have it.
function appClass(text) {
    const c = String(text ?? "").trim();
    return classRe.test(c) ? c : "";
}

function minutes(hm) {
    return timeRe.test(hm) ? parseInt(hm.slice(0, 2), 10) * 60 + parseInt(hm.slice(3), 10) : -1;
}

function sameClass(a, b) {
    return String(a).toLowerCase() === String(b).toLowerCase();
}

function saneSchedule(s) {
    const d = defaults().schedule;
    if (!s || typeof s !== "object")
        return d;
    const days = Array.isArray(s.days) ? s.days.filter(n => Number.isInteger(n) && n >= 1 && n <= 7) : d.days;
    const start = minutes(s.start), end = minutes(s.end);
    const ok = start >= 0 && end > start;
    return { days: Array.from(new Set(days)).sort(), start: ok ? s.start : d.start, end: ok ? s.end : d.end };
}

function saneApps(list) {
    const out = [];
    for (const a of Array.isArray(list) ? list : []) {
        const c = appClass(a && a.class);
        if (c !== "" && !out.some(o => sameClass(o.class, c)))
            out.push({ name: typeof a.name === "string" && a.name.trim() !== "" ? a.name.trim().slice(0, 64) : c, class: c });
    }
    return out.slice(0, maxApps);
}

// A parsed config.json (or anything) as a valid config; null is the
// defaults, as root seeds them.
function sane(raw) {
    if (!raw || typeof raw !== "object")
        return defaults();
    const sites = Array.isArray(raw.sites) ? raw.sites.map(domain).filter(s => s !== "") : [];
    return {
        version: 1,
        schedule: saneSchedule(raw.schedule),
        sites: Array.from(new Set(sites)).slice(0, maxSites),
        apps: saneApps(raw.apps),
        offUntil: parseDate(raw.offUntil) !== null ? raw.offUntil : ""
    };
}

function with_(c, key, value) {
    return Object.assign({}, c, { [key]: value });
}

function withSite(c, site) {
    const d = domain(site);
    if (d === "" || c.sites.includes(d) || c.sites.length >= maxSites)
        return c;
    return with_(c, "sites", c.sites.concat([d]));
}

function withoutSite(c, site) {
    return with_(c, "sites", c.sites.filter(s => s !== site));
}

function hasApp(c, cls) {
    return c.apps.some(a => sameClass(a.class, cls));
}

function withApp(c, name, cls) {
    const k = appClass(cls);
    if (k === "" || hasApp(c, k) || c.apps.length >= maxApps)
        return c;
    return with_(c, "apps", c.apps.concat([{ name: String(name || k).trim().slice(0, 64), class: k }]));
}

function withoutApp(c, cls) {
    return with_(c, "apps", c.apps.filter(a => !sameClass(a.class, cls)));
}

function withDay(c, day, on) {
    const days = on ? Array.from(new Set(c.schedule.days.concat([day]))).sort() : c.schedule.days.filter(d => d !== day);
    return with_(c, "schedule", Object.assign({}, c.schedule, { days: days }));
}

// A new start or end, or the config unchanged when it would end the
// window before it starts.
function withTime(c, key, hm) {
    const next = Object.assign({}, c.schedule, { [key]: hm });
    if (minutes(next.start) < 0 || minutes(next.end) <= minutes(next.start))
        return c;
    return with_(c, "schedule", next);
}

// Time off through `iso` (the last day off), or none for "". A day
// before today is none. Root reads it from config.json as it is, even
// inside the window: it is the one way to lift the block for days.
function withOffUntil(c, iso) {
    const off = parseDate(iso) !== null && iso >= today() ? iso : "";
    return off === c.offUntil ? c : with_(c, "offUntil", off);
}

// True when `next` blocks less than `c`: a site, app or day gone, a later
// start or an earlier end. Root keeps the wider one during the window.
function narrows(c, next) {
    if (c.sites.some(s => !next.sites.includes(s)) || c.apps.some(a => !hasApp(next, a.class)))
        return true;
    const a = c.schedule, b = next.schedule;
    return a.days.some(d => !b.days.includes(d)) || minutes(b.start) > minutes(a.start) || minutes(b.end) < minutes(a.end);
}

// The blocked app for a window class, or null.
function appFor(apps, cls) {
    return (apps ?? []).find(a => sameClass(a.class, cls)) ?? null;
}
