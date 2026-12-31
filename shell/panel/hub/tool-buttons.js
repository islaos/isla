// The panel's tools, left to right: each one's tooltip name and keys, glyph, and a fuller `label` where the name says too little.
.pragma library

// `key(id)` is the configured bind's text, `glyph` the theme's glyphs, `edit` the last tool's translated name.
function list(key, glyph, edit) {
    const launcher = key("launcher"); // i18n: not text
    // One tap of Super searches, two open this panel (SuperTap).
    const search = launcher ? qsTrId("panel.toolButtons.twicePanel").split("%1").join(launcher) : "";
    return [
        { title: qsTrId("panel.toolButtons.capture"), hint: key("capture"), glyph: glyph.capture }, // i18n: not text
        {
            title: qsTrId("panel.toolButtons.searchApps"),
            hint: search,
            label: qsTrId("panel.toolButtons.searchAppsSuperSuperTwice"),
            glyph: glyph.search,
        },
        { title: qsTrId("panel.toolButtons.features"), hint: key("features"), glyph: glyph.compassOutline }, // i18n: not text
        { title: qsTrId("panel.toolButtons.settings"), hint: key("settings"), glyph: glyph.settings }, // i18n: not text
        { title: qsTrId("panel.toolButtons.power"), glyph: glyph.power },
        { title: edit, hint: "E", glyph: String.fromCodePoint(0xf03eb) }, // i18n: not text
    ];
}
