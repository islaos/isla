// The panel's tools, left to right: each one's tooltip name and keys, glyph, and a fuller `label` where the name says too little.
.pragma library

// `key(id)` is the configured bind's text, `glyph` the theme's glyphs, `edit` the last tool's translated name.
function list(key, glyph, edit) {
    const launcher = key("launcher"); // i18n: not text
    // One tap of Super searches, two open this panel (SuperTap).
    const search = launcher ? launcher + ", " + launcher + " twice: panel" : ""; // i18n: not text
    return [
        { title: "Capture", hint: key("capture"), glyph: glyph.capture }, // i18n: not text
        {
            title: "Search apps",
            hint: search,
            label: "Search apps (Super; Super twice opens the panel)",
            glyph: glyph.search,
        }, // i18n: not text
        { title: "Features", hint: key("features"), glyph: glyph.compassOutline }, // i18n: not text
        { title: "Settings", hint: key("settings"), glyph: glyph.settings }, // i18n: not text
        { title: "Power", glyph: glyph.power }, // i18n: not text
        { title: edit, hint: "E", glyph: String.fromCodePoint(0xf03eb) }, // i18n: not text
    ];
}
