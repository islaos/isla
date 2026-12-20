// One-time rewrites of values older versions saved in state.json: the "noctalia" theme, now "palette", the community palette source, now its built-in, and a moving wallpaper's own Match the display, now the shader frame rate.
.pragma library

.import "../../palette/palettes.js" as Palettes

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
    if (moveFullRate(next))
        changed = true;
    return changed ? next : null;
}

// A moving wallpaper with `fullRate` (the per-wallpaper Match the
// display) makes the one shader frame rate "display"; the key goes.
function moveFullRate(next) {
    const motion = next.wallpaperMotion;
    if (!motion || typeof motion !== "object")
        return false;
    let found = false;
    let on = false;
    const rewritten = {};
    for (const [output, entry] of Object.entries(motion)) {
        if (entry && typeof entry === "object" && "fullRate" in entry) {
            found = true;
            on = on || entry.fullRate === true;
            const copy = Object.assign({}, entry);
            delete copy.fullRate;
            rewritten[output] = copy;
        } else {
            rewritten[output] = entry;
        }
    }
    if (!found)
        return false;
    next.wallpaperMotion = rewritten;
    if (on)
        next.wallpaperShaderRate = "display";
    return true;
}
