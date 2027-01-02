// The plugin host's pure rules: what to load or drop, file URLs, readable errors, the helper's backoff, control options and launcher results.
.pragma library

// What makes a loaded plugin stale: its folder, version, files or a new
// enable (`since`, so a quick disable and enable reloads it). Field by
// field: an object's key order does not survive a QML var property.
function key(entry) {
    const files = (list) => (list ?? []).map((c) => c.id + "=" + c.file);
    return JSON.stringify([
        entry.dir,
        entry.version,
        files(entry.glances),
        files(entry.launcher),
        files(entry.ipc),
        files(entry.controls),
        files(entry.views),
        entry.helper,
        entry.since,
    ]);
}

function wanted(entry) {
    return entry.enabled && !entry.error;
}

// `list --json`'s output; [] when it does not parse, so nothing stale runs.
function listing(text) {
    try {
        const entries = JSON.parse(text);
        return Array.isArray(entries) ? entries : [];
    } catch (error) {
        return [];
    }
}

// The ids plugins.json enables; none when it does not parse.
function enabledIds(text) {
    try {
        const list = JSON.parse(text).enabled;
        return Array.isArray(list) ? list : [];
    } catch (error) {
        return [];
    }
}

// Whatever a listing says, an id plugins.json does not enable is off.
function gate(entries, enabled) {
    return entries.map((e) =>
        e.enabled && !enabled.includes(e.id)
            ? Object.assign({}, e, {
                  enabled: false,
              })
            : e
    );
}

// `loaded` maps an id to the key it was loaded with.
function plan(loaded, entries) {
    const keys = {};
    for (const e of entries.filter(wanted)) keys[e.id] = key(e);
    return {
        drop: Object.keys(loaded).filter((id) => keys[id] !== loaded[id]),
        add: entries.filter((e) => wanted(e) && keys[e.id] !== loaded[e.id]),
        keep: entries.filter((e) => wanted(e) && keys[e.id] === loaded[e.id]),
    };
}

// The CLI's arguments for a changed setting; `--` lets a value start
// with a dash.
function setArgs(plugin, key, value) {
    return ["set", "--", plugin, key, String(value)]; // i18n: not text
}

// The listing's entries `status` reports: enabled or broken ones.
function reported(entries) {
    return entries.filter((e) => e.enabled || e.error);
}

function fileUrl(path) {
    return "file://" + path.split("/").map(encodeURIComponent).join("/");
}

// A component's errors as one line, its paths relative to the plugin.
function reason(error, dir) {
    const text = String(error && error.message ? error.message : error);
    const prefix = fileUrl(dir) + "/";
    return text.split(prefix).join("").trim().split("\n").join("; ").slice(0, 300);
}

// Seconds before the helper's restart after its `crashes`th exit in a
// row, -1 to give up.
function backoff(crashes) {
    return crashes > 5 ? -1 : Math.pow(2, crashes - 1);
}

function line(value, limit) {
    return typeof value === "string" ? value.replace(/\s+/g, " ").slice(0, limit) : "";
}

// Whether two lists hold the same objects in the same order.
function same(a, b) {
    return a.length === b.length && a.every((item, i) => item === b[i]);
}

// A control's options: at most four well formed ones, none for fewer than two.
function options(list) {
    if (!Array.isArray(list)) return [];
    const found = list
        .filter((o) => o && typeof o.value === "string" && o.value !== "" && line(o.label, 40) !== "")
        .slice(0, 4)
        .map((o) => ({
            value: o.value,
            label: line(o.label, 40),
            glyph: line(o.glyph, 4),
        }));
    return found.length < 2 ? [] : found;
}

// A source's answer as at most five well formed results, ranked no
// higher than an app's own name.
function results(list) {
    if (!Array.isArray(list)) return [];
    return list
        .filter((r) => r && line(r.title, 80) !== "")
        .slice(0, 5)
        .map((r) => ({
            title: line(r.title, 80),
            sub: line(r.sub, 160),
            glyph: line(r.glyph, 4),
            score: typeof r.score === "number" ? Math.max(1, Math.min(440, r.score)) : 430,
            item: r,
        }));
}
