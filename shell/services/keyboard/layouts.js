// Pure parts of the keyboard layouts: hyprctl's option answers, evdev.lst's layout and variant names, and how a saved order compares with Hyprland's.
.pragma library

// `hyprctl -j getoption input:kb_layout` into its string ("us,br");
// Hyprland reports an empty one as "[[EMPTY]]".
function option(text) {
    try {
        const str = JSON.parse(text).str ?? "";
        return str === "[[EMPTY]]" ? "" : str;
    } catch (e) {
        return "";
    }
}

// evdev.lst's "! layout" and "! variant" sections into names by key:
// "us" -> "English (US)", "us:intl" -> "English (US, intl., with dead keys)".
function names(text) {
    const out = {};
    let section = "";
    for (const line of text.split("\n")) {
        if (line.startsWith("! ")) {
            section = line.slice(2).trim();
            continue;
        }
        const m = line.match(/^\s+(\S+)\s+(.+)$/);
        if (!m) continue;
        if (section === "layout") out[m[1]] = m[2].trim();
        else if (section === "variant") {
            const v = m[2].match(/^(\S+):\s*(.+)$/);
            if (v) out[v[1] + ":" + m[1]] = v[2].trim();
        }
    }
    return out;
}

// "us,br" and ",abnt2" into [{ code, variant, name }].
function parse(layouts, variants, known) {
    const vs = (variants ?? "").split(",");
    return (layouts ?? "")
        .split(",")
        .map((s) => s.trim())
        .filter((s) => s !== "")
        .map((code, i) => {
            const variant = (vs[i] ?? "").trim();
            const name = known[variant !== "" ? code + ":" + variant : code] ?? known[code] ?? code.toUpperCase();
            return { code: code, variant: variant, name: name };
        });
}

// `hyprctl -j devices` into the main keyboard's keymap name, "" if none.
function activeKeymap(text) {
    try {
        const keyboards = JSON.parse(text).keyboards ?? [];
        return (keyboards.find((k) => k.main) ?? keyboards[0])?.active_keymap ?? "";
    } catch (e) {
        return "";
    }
}

function join(list, key) {
    return list.map((l) => l[key]).join(",");
}

// "same" (the saved order is Hyprland's), "reordered" (the same layouts in
// another order) or "other" (Nix lists other layouts now).
function compare(saved, current) {
    const key = (l) => l.code + ":" + l.variant;
    const a = saved.map(key);
    const b = current.map(key);
    if (a.join() === b.join()) return "same"; // i18n: not text
    return a.length === b.length && a.slice().sort().join() === b.slice().sort().join() ? "reordered" : "other"; // i18n: not text
}
