// The panel's tools, left to right: each one's tooltip name and keys, glyph, and a fuller `label` where the name says too little.
.pragma library

// `key(id)` is the configured bind's text, `glyph` the theme's glyphs, `edit` the last tool's translated name.
function list(key, glyph, edit) {
    const launcher = key("launcher"); // i18n: not text
    // One tap of Super searches, two open this panel (SuperTap).
    const search = launcher ? qsTr("%1, %1 twice: panel").split("%1").join(launcher) : "";
    return [
        { title: qsTr("Capture"), hint: key("capture"), glyph: glyph.capture }, // i18n: not text
        {
            title: qsTr("Search apps"),
            hint: search,
            label: qsTr("Search apps (Super; Super twice opens the panel)"),
            glyph: glyph.search,
        },
        { title: qsTr("Features"), hint: key("features"), glyph: glyph.compassOutline }, // i18n: not text
        { title: qsTr("Settings"), hint: key("settings"), glyph: glyph.settings }, // i18n: not text
        { title: qsTr("Power"), glyph: glyph.power },
        { title: edit, hint: "E", glyph: String.fromCodePoint(0xf03eb) }, // i18n: not text
    ];
}
