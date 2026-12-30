// Reads user theme files and resolves any theme (built-in or user) to its full token set, with readable errors.
.pragma library
.import "color.js" as C
.import "derive.js" as D
.import "builtins.js" as B
.import "parts/resolve-file.js" as F

function parseFile(...a) {
    return F.parseFile(...a);
}

// The entry `id` in `entries`, of `variant` when there is one.
// "noctalia" is the Palette theme's id before #45: theme files that still
// extend it, and a saved choice read before its migration, find "palette".
function find(entries, id, variant) {
    const want = id === "noctalia" ? "palette" : id;
    return entries.find((e) => e.id === want && e.variant === variant) || entries.find((e) => e.id === want) || null;
}

// The entry's `extends` chain, child first, and the variant it ends up
// with.
function chain(entries, entry, errors) {
    const layers = [];
    let variant = entry.variant;
    let at = entry;
    while (at) {
        if (layers.indexOf(at) >= 0 || layers.length > 8) {
            errors.push(`${entry.file || entry.id}: "extends" loops back on itself`); // i18n: not text
            break;
        }
        layers.push(at);
        variant = variant || at.variant;
        if (!at.extends) break;
        const parent = find(entries, at.extends, variant);
        if (!parent) errors.push(`${at.file || at.id}: extends "${at.extends}", which is no theme`); // i18n: not text
        at = parent;
    }
    return {
        layers: layers,
        variant: variant || "dark",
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
        if (!(name in layer.tokens)) continue;
        const c = value(layer.tokens[name], palette);
        if (c) return c;
        errors.push(
            `${layer.file || layer.id}: token "${name}" is not a color (${JSON.stringify(layer.tokens[name])}), falls back` // i18n: not text
        );
    }
    return null;
}

// The full token set (color objects) of `entry`, every problem in `errors`.
function resolve(entries, entry, palette, errors) {
    const merged = chain(entries, entry, errors);
    const given = {};
    for (const layer of merged.layers)
        for (const name of Object.keys(layer.tokens))
            if (D.names.indexOf(name) < 0) errors.push(`${layer.file || layer.id}: unknown token "${name}" ignored`); // i18n: not text
    for (const name of D.names) {
        const c = pick(merged.layers, name, palette, errors);
        if (c) given[name] = c;
    }
    for (const seed of ["sheet", "ink"])
        if (!given[seed]) {
            errors.push(
                `${entry.file || entry.id}: no usable "${seed}", falls back to the built-in ${merged.variant} theme's` // i18n: not text
            );
            const fallback = merged.variant === "light" ? B.light(palette) : B.dark(palette);
            given[seed] =
                value(fallback.tokens[seed], palette) || C.parse(merged.variant === "light" ? "#eff1f5" : "#000000");
        }
    return {
        variant: merged.variant,
        tokens: D.derive(merged.variant, given, entry.ladder, entry.contrast !== "exact"),
    };
}

// Text roles the file itself gave that the derivation had to move to hold
// their contrast targets, as log lines.
function corrections(entry, palette, resolved) {
    const out = [];
    for (const name of ["ink", "inkDim", "inkFaint", "inkDisabled", "accent", "danger", "success", "warning"]) {
        const given = value(entry.tokens[name], palette);
        if (given && C.qt(given) !== C.qt(resolved.tokens[name]))
            out.push(
                `${entry.file}: "${name}" ${C.css(given)} moved to ${C.css(resolved.tokens[name])} to hold its contrast` // i18n: not text
            );
    }
    return out;
}
