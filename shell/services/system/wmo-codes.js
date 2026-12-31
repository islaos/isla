// WMO weather codes, grouped the way Open-Meteo documents them, to Theme.glyph keys and condition names.
.pragma library

function span(from, to) {
    const out = [];
    for (let c = from; c <= to; c++) out.push(c);
    return out;
}

// [[codes], value] pairs into one code -> value lookup.
function table(groups) {
    const out = {};
    for (const [codes, value] of groups) for (const c of codes) out[c] = value;
    return out;
}

const glyphs = table([
    [[0, 1], "sunny"],
    [[2], "partlyCloudy"],
    [[3], "cloudy"],
    [[45, 48], "fog"],
    [span(51, 57), "rainy"],
    [[61, 63, 80, 81], "rainy"],
    [[65, 82], "pouring"],
    [[66, 67], "snowyRainy"],
    [span(71, 77).concat([85, 86]), "snowy"],
    [[95], "lightning"],
    [[96, 99], "lightningRainy"],
]);

const nightGlyphs = {
    sunny: "night",
    partlyCloudy: "nightPartlyCloudy",
};

const conditions = table([
    [[0], QT_TRID_NOOP("system.wmoCodes.clear")],
    [[1], QT_TRID_NOOP("system.wmoCodes.mostlyClear")],
    [[2], QT_TRID_NOOP("system.wmoCodes.partlyCloudy")],
    [[3], QT_TRID_NOOP("system.wmoCodes.overcast")],
    [[45, 48], QT_TRID_NOOP("system.wmoCodes.fog")],
    [span(51, 57), QT_TRID_NOOP("system.wmoCodes.drizzle")],
    [span(61, 67).concat(span(80, 82)), QT_TRID_NOOP("system.wmoCodes.rain")],
    [span(71, 77).concat([85, 86]), QT_TRID_NOOP("system.wmoCodes.snow")],
]);

// The Theme.glyph key for `code`, its night variant when not `isDay`.
function glyphKey(code, isDay) {
    const key = glyphs[code] || "cloudy";
    return isDay ? key : nightGlyphs[key] || key;
}

// The English condition name for `code`, empty when unknown.
function english(code) {
    return conditions[code] || (code >= 95 ? QT_TRID_NOOP("system.wmoCodes.thunderstorm") : "");
}

// The same in the interface's language.
function condition(code) {
    const name = english(code);
    return name && qsTrId(name);
}
