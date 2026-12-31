// The Wallhaven page's head line: the site, the ratings, the size and the ratios the search filters by.
.pragma library
.import "../i18n/fill.js" as Fill

function ratings(f, keyed) {
    const on = [f.sfw ? qsTr("safe for work") : "", f.sketchy ? qsTr("sketchy") : "", f.nsfw && keyed ? "NSFW" : ""]; // i18n: not text
    const named = on.filter((w) => w);
    if (named.length === 0) return qsTr("safe for work");
    return named.reduce((a, b) => Fill.fill(qsTr("%1 and %2"), [a, b]));
}

function shape(ratio) {
    const list = ratio.split(",");
    if (list.length > 1) return qsTr("%n ratio(s)", "", list.length);
    if (ratio === "landscape") return qsTr("wide");
    return ratio === "portrait" ? qsTr("portrait") : ratio.replace("x", ":");
}

// `f` is SearchFilters.
function line(f, keyed) {
    const parts = ["wallhaven.cc", ratings(f, keyed)];
    if (f.sizeMode === "atleast") parts.push(Fill.fill(qsTr("%1 and up"), [f.size]));
    else if (f.sizeMode === "exact") parts.push(Fill.fill(qsTr("%1 only"), [f.size]));
    if (f.ratio !== "") parts.push(shape(f.ratio));
    return parts.join(", ");
}
