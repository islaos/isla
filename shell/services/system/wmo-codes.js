// WMO weather codes, grouped the way Open-Meteo documents them, to Theme.glyph keys and condition names.
.pragma library

function span(from, to) {
    const out = [];
    for (let c = from; c <= to; c++)
        out.push(c);
    return out;
}

// [[codes], value] pairs into one code -> value lookup.
function table(groups) {
    const out = {};
    for (const [codes, value] of groups)
        for (const c of codes)
            out[c] = value;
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
    [[96, 99], "lightningRainy"]
]);

const nightGlyphs = {
    sunny: "night",
    partlyCloudy: "nightPartlyCloudy"
};

const conditions = table([
    [[0], "Clear"],
    [[1], "Mostly clear"],
    [[2], "Partly cloudy"],
    [[3], "Overcast"],
    [[45, 48], "Fog"],
    [span(51, 57), "Drizzle"],
    [span(61, 67).concat(span(80, 82)), "Rain"],
    [span(71, 77).concat([85, 86]), "Snow"]
]);

// The Theme.glyph key for `code`, its night variant when not `isDay`.
function glyphKey(code, isDay) {
    const key = glyphs[code] || "cloudy";
    return isDay ? key : (nightGlyphs[key] || key);
}

// A short condition name for `code`, empty when unknown.
function condition(code) {
    return conditions[code] || (code >= 95 ? "Thunderstorm" : "");
}
