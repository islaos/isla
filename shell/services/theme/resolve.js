// Reads user theme files and resolves any theme (built-in or user) to its full token set, with readable errors.
.pragma library
.import "color.js" as C
.import "derive.js" as D
.import "builtins.js" as B

var keys = ["name", "variant", "extends", "tokens", "contrast", "ladder"];

// The file's JSON object, or null with the reason in `errors`.
function readObject(fileName, text, errors) {
    let raw;
    try {
        raw = JSON.parse(text);
    } catch (e) {
        errors.push(`${fileName}: not valid JSON (${e.message})`);
        return null;
    }
    if (raw === null || typeof raw !== "object" || Array.isArray(raw)) {
        errors.push(`${fileName}: the file must hold one JSON object`);
        return null;
    }
    return raw;
}

function isObject(v) {
    return v !== null && typeof v === "object" && !Array.isArray(v);
}

// The entry's fields from the file's object, each checked.
function fields(fileName, raw) {
    const base = fileName.replace(/\.json$/, "");
    const named = typeof raw.name === "string" && raw.name.trim() !== "";
    const ladder = typeof raw.ladder === "number" && raw.ladder >= 1 && raw.ladder <= 3;
    return {
        id: "file:" + base,
        name: named ? raw.name.trim() : base,
        variant: raw.variant === "dark" || raw.variant === "light" ? raw.variant : undefined,
        extends: typeof raw.extends === "string" ? raw.extends : "",
        tokens: isObject(raw.tokens) ? raw.tokens : {},
        contrast: raw.contrast === "exact" ? "exact" : "auto",
        ladder: ladder ? raw.ladder : 0,
        file: fileName
    };
}

// A user theme file's text as an entry: {id, name, variant, extends,
// tokens, contrast, ladder, file}. `id` is "file:" plus the file's base
// name, so a user theme never shadows a built-in. Returns null with
// `errors` filled when the file cannot be used at all; smaller problems
// are logged in `errors` and the entry still returned.
function parseFile(fileName, text, errors) {
    const raw = readObject(fileName, text, errors);
    if (!raw)
        return null;
    const entry = fields(fileName, raw);
    for (const key of Object.keys(raw).filter(k => keys.indexOf(k) < 0))
        errors.push(`${fileName}: unknown key "${key}" ignored`);
    if (raw.tokens !== undefined && !isObject(raw.tokens))
        errors.push(`${fileName}: "tokens" must be an object, ignored`);
    if (raw.variant !== undefined && entry.variant === undefined)
        errors.push(`${fileName}: "variant" must be "dark" or "light"`);
    if (entry.variant === undefined && !entry.extends) {
        errors.push(`${fileName}: needs "variant" ("dark" or "light") or "extends"`);
        return null;
    }
    return entry;
}

// The entry `id` in `entries`, of `variant` when there is one.
// "noctalia" is the Palette theme's id before #45: theme files that still
// extend it, and a saved choice read before its migration, find "palette".
function find(entries, id, variant) {
    const want = id === "noctalia" ? "palette" : id;
    return entries.find(e => e.id === want && e.variant === variant) || entries.find(e => e.id === want) || null;
}

// The entry's `extends` chain, child first, and the variant it ends up
// with.
function chain(entries, entry, errors) {
    const layers = [];
    let variant = entry.variant;
    let at = entry;
    while (at) {
        if (layers.indexOf(at) >= 0 || layers.length > 8) {
            errors.push(`${entry.file || entry.id}: "extends" loops back on itself`);
            break;
        }
        layers.push(at);
        variant = variant || at.variant;
        if (!at.extends)
            break;
        const parent = find(entries, at.extends, variant);
        if (!parent)
            errors.push(`${at.file || at.id}: extends "${at.extends}", which is no theme`);
        at = parent;
    }
    return {
        layers: layers,
        variant: variant || "dark"
    };
}

// A token's text as a color: a CSS color or "palette:<role>" (colors.json).
function value(text, palette) {
    if (typeof text === "string" && text.indexOf("palette:") === 0) {
        const role = text.slice(8);
        return Object.prototype.hasOwnProperty.call(palette, role) ? C.parse(palette[role]) : null;
    }
    return C.parse(text);
}

// One token through the chain: the nearest layer's value that is a color.
// A layer's unusable value is logged against its file and the parent's
// value taken instead.
function pick(layers, name, palette, errors) {
    for (const layer of layers) {
        if (!(name in layer.tokens))
            continue;
        const c = value(layer.tokens[name], palette);
        if (c)
            return c;
        errors.push(`${layer.file || layer.id}: token "${name}" is not a color (${JSON.stringify(layer.tokens[name])}), falls back`);
    }
    return null;
}

// The full token set (color objects) of `entry`, every problem in `errors`.
function resolve(entries, entry, palette, errors) {
    const merged = chain(entries, entry, errors);
    const given = {};
    for (const layer of merged.layers)
        for (const name of Object.keys(layer.tokens))
            if (D.names.indexOf(name) < 0)
                errors.push(`${layer.file || layer.id}: unknown token "${name}" ignored`);
    for (const name of D.names) {
        const c = pick(merged.layers, name, palette, errors);
        if (c)
            given[name] = c;
    }
    for (const seed of ["sheet", "ink"])
        if (!given[seed]) {
            errors.push(`${entry.file || entry.id}: no usable "${seed}", falls back to the built-in ${merged.variant} theme's`);
            const fallback = merged.variant === "light" ? B.light(palette) : B.dark(palette);
            given[seed] = value(fallback.tokens[seed], palette) || C.parse(merged.variant === "light" ? "#eff1f5" : "#000000");
        }
    return {
        variant: merged.variant,
        tokens: D.derive(merged.variant, given, entry.ladder, entry.contrast !== "exact")
    };
}

// Text roles the file itself gave that the derivation had to move to hold
// their contrast targets, as log lines.
function corrections(entry, palette, resolved) {
    const out = [];
    for (const name of ["ink", "inkDim", "inkFaint", "inkDisabled", "accent", "danger", "success", "warning"]) {
        const given = value(entry.tokens[name], palette);
        if (given && C.qt(given) !== C.qt(resolved.tokens[name]))
            out.push(`${entry.file}: "${name}" ${C.css(given)} moved to ${C.css(resolved.tokens[name])} to hold its contrast`);
    }
    return out;
}
