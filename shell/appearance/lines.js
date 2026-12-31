// The Appearance group's lines: where the colors come from, and the palette service's English reasons (ThemePalette.problem, which `isla-theme status` prints) in the chosen language.
.pragma library
.import "../services/i18n/fill.js" as Fill

const sentences = [
    [
        "No file yet: create ~/.config/isla/palette.json (see docs/themes.md)", // i18n: not text
        QT_TRID_NOOP("appearance.lines.noFileYetCreateConfig"),
    ],
    [
        "No wallpaper yet: pick one and its colors follow", // i18n: not text
        QT_TRID_NOOP("appearance.lines.noWallpaperYetPickOne"),
    ],
    ["matugen could not read this image", QT_TRID_NOOP("appearance.lines.matugenCouldNotReadThis")], // i18n: not text
    ["matugen gave no colors", QT_TRID_NOOP("appearance.lines.matugenGaveNoColors")], // i18n: not text
];

// A reason with a detail after a colon (a parser's message, role names), which stays as it came.
const detailed = [
    ["palette.json is not valid JSON: ", QT_TRID_NOOP("appearance.lines.paletteJsonIsNotValid")], // i18n: not text
    ["palette.json misses colors: ", QT_TRID_NOOP("appearance.lines.paletteJsonMissesColors")], // i18n: not text
];

function problem(reason) {
    const whole = sentences.find((pair) => pair[0] === reason);
    if (whole) return qsTrId(whole[1]);
    const found = detailed.find((d) => reason.startsWith(d[0]));
    return found ? Fill.fill(qsTrId(found[1]), [reason.slice(found[0].length)]) : reason;
}

// `builtin` is the chosen built-in palette's name.
function source(id, builtin) {
    if (id === "builtin") return "Isla, " + builtin; // i18n: not text
    if (id === "custom") return qsTrId("appearance.lines.yourFileConfigIslaPalette");
    return qsTrId("appearance.lines.generatedFromTheWallpaperWith");
}
