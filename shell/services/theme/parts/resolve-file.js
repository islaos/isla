// Reads a user theme file as an entry: its JSON checked, its fields cleaned, the problems logged in `errors`.
.pragma library

var keys = ["name", "variant", "extends", "tokens", "contrast", "ladder"];

// The file's JSON object, or null with the reason in `errors`.
function readObject(fileName, text, errors) {
    let raw;
    try {
        raw = JSON.parse(text);
    } catch (e) {
        errors.push(`${fileName}: not valid JSON (${e.message})`); // i18n: not text
        return null;
    }
    if (raw === null || typeof raw !== "object" || Array.isArray(raw)) {
        errors.push(`${fileName}: the file must hold one JSON object`); // i18n: not text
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
        file: fileName,
    };
}

// A user theme file's text as an entry: {id, name, variant, extends,
// tokens, contrast, ladder, file}. `id` is "file:" plus the file's base
// name, so a user theme never shadows a built-in. Returns null with
// `errors` filled when the file cannot be used at all; smaller problems
// are logged in `errors` and the entry still returned.
function parseFile(fileName, text, errors) {
    const raw = readObject(fileName, text, errors);
    if (!raw) return null;
    const entry = fields(fileName, raw);
    for (const key of Object.keys(raw).filter((k) => keys.indexOf(k) < 0))
        errors.push(`${fileName}: unknown key "${key}" ignored`); // i18n: not text
    if (raw.tokens !== undefined && !isObject(raw.tokens))
        errors.push(`${fileName}: "tokens" must be an object, ignored`); // i18n: not text
    if (raw.variant !== undefined && entry.variant === undefined)
        errors.push(`${fileName}: "variant" must be "dark" or "light"`); // i18n: not text
    if (entry.variant === undefined && !entry.extends) {
        errors.push(`${fileName}: needs "variant" ("dark" or "light") or "extends"`); // i18n: not text
        return null;
    }
    return entry;
}
