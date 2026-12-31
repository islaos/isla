// A plugin's own texts, { language: { key: text } }: the one for the interface's language, its plural form, and the manifest's.
.pragma library

// The languages to try for "pt_BR": pt-BR, pt, then en.
function order(code) {
    return [code.replace("_", "-"), code.split("_")[0], "en"]; // i18n: not text
}

// Portuguese and French count 0 and 1 as one; the rest here only 1.
function form(text, language, count) {
    if (typeof text === "string") return text;
    const one = /^(pt|fr)\b/.test(language) ? Math.abs(count) < 2 : count === 1;
    return (one ? text.one : undefined) ?? text.other;
}

// The text `key` in `code`'s language or English; the key itself when no language has it.
function text(texts, code, key, count) {
    const language = order(code).find((name) => texts?.[name]?.[key] !== undefined);
    if (!language) return key;
    const found = form(texts[language][key], language, count ?? 0);
    return count === undefined ? found : found.split("%n").join(String(count));
}

// What plugin.json says (`fallback`), or the plugin's translation of it.
function manifest(texts, code, name, fallback) {
    const key = "manifest." + name;
    const found = text(texts, code, key);
    return found === key ? fallback : found;
}

// A declared setting with its label, description and choices translated.
function setting(texts, code, spec) {
    if (!spec) return spec;
    const own = (name, fallback) => manifest(texts, code, "settings." + spec.key + "." + name, fallback);
    const words = {
        label: own("label", spec.label), // i18n: not text
        description: own("description", spec.description), // i18n: not text
    };
    if (spec.choices)
        words.choices = spec.choices.map((c) => ({ value: c.value, label: own("choices." + c.value, c.label) })); // i18n: not text
    return Object.assign({}, spec, words);
}
