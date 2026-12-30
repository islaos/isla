// The Appearance group's lines: where the colors come from, and the palette service's English reasons (ThemePalette.problem, which `isla-theme status` prints) in the chosen language.
.pragma library
.import "../services/i18n/fill.js" as Fill

const sentences = [
    QT_TR_NOOP("No file yet: create ~/.config/isla/palette.json (see docs/themes.md)"),
    QT_TR_NOOP("No wallpaper yet: pick one and its colors follow"),
    QT_TR_NOOP("matugen could not read this image"),
    QT_TR_NOOP("matugen gave no colors"),
];

// A reason with a detail after a colon (a parser's message, role names), which stays as it came.
const detailed = [
    ["palette.json is not valid JSON: ", QT_TR_NOOP("palette.json is not valid JSON: %1")], // i18n: not text
    ["palette.json misses colors: ", QT_TR_NOOP("palette.json misses colors: %1")], // i18n: not text
];

function problem(reason) {
    if (sentences.includes(reason)) return qsTr(reason);
    const found = detailed.find((d) => reason.startsWith(d[0]));
    return found ? Fill.fill(qsTr(found[1]), [reason.slice(found[0].length)]) : reason;
}

// `builtin` is the chosen built-in palette's name.
function source(id, builtin) {
    if (id === "builtin") return "Isla, " + builtin; // i18n: not text
    if (id === "custom") return qsTr("Your file, ~/.config/isla/palette.json");
    return qsTr("Generated from the wallpaper with matugen");
}
