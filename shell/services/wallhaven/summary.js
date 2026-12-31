// The Wallhaven page's head line: the site, the ratings, the size and the ratios the search filters by.
.pragma library
.import "../i18n/fill.js" as Fill

function ratings(f, keyed) {
    const on = [
        f.sfw ? qsTrId("wallhaven.summary.safeForWork") : "",
        f.sketchy ? qsTrId("wallhaven.summary.sketchy") : "",
        f.nsfw && keyed ? "NSFW" : "", // i18n: not text
    ];
    const named = on.filter((w) => w);
    if (named.length === 0) return qsTrId("wallhaven.summary.safeForWork");
    return named.reduce((a, b) => Fill.fill(qsTrId("wallhaven.summary.and"), [a, b]));
}

function shape(ratio) {
    const list = ratio.split(",");
    if (list.length > 1) return qsTrId("wallhaven.summary.nRatioS", list.length);
    if (ratio === "landscape") return qsTrId("wallhaven.summary.wide");
    return ratio === "portrait" ? qsTrId("wallhaven.summary.portrait") : ratio.replace("x", ":");
}

// `f` is SearchFilters.
function line(f, keyed) {
    const parts = ["wallhaven.cc", ratings(f, keyed)];
    if (f.sizeMode === "atleast") parts.push(Fill.fill(qsTrId("wallhaven.summary.andUp"), [f.size]));
    else if (f.sizeMode === "exact") parts.push(Fill.fill(qsTrId("wallhaven.summary.only"), [f.size]));
    if (f.ratio !== "") parts.push(shape(f.ratio));
    return parts.join(", ");
}
