// One-time rewrites of values older versions saved in state.json: the "noctalia" theme, now "palette", and the community palette source, now its built-in.
.pragma library

.import "../palette/palettes.js" as Palettes

// `raw` is the file as saved. Returns the rewritten object, or null when
// nothing changes. The old `paletteCommunity` key goes with its source.
function apply(raw) {
    const next = Object.assign({}, raw);
    let changed = false;
    for (const key of ["lightTheme", "darkTheme"])
        if (next[key] === "noctalia") {
            next[key] = "palette";
            changed = true;
        }
    // The community source read Noctalia's offline cache. Its palette, ADW
    // unless one was picked, becomes the built-in of that name; one Isla
    // does not ship keeps the saved built-in.
    if (next.paletteSource === "community") {
        // Built-in ids are their names in lower case ("adw", "laguna");
        // builtin() falls back to the first for an unknown id.
        const name = String(next.paletteCommunity ?? "ADW").toLowerCase();
        if (Palettes.builtin(name).id === name)
            next.paletteBuiltin = name;
        next.paletteSource = "builtin";
        changed = true;
    }
    if ("paletteCommunity" in next) {
        delete next.paletteCommunity;
        changed = true;
    }
    return changed ? next : null;
}
